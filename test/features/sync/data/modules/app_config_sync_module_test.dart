import 'dart:typed_data';

import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/sync/data/modules/app_config_sync_module.dart';
import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/session_generation.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepo extends Fake implements ProfileRepository {
  _FakeProfileRepo({this.withAvatar = false});
  bool withAvatar;
  ProfileFailure? fetchFailure;
  ProfileFailure? avatarFailure;
  int fetches = 0;
  int downloads = 0;

  @override
  Future<Profile> fetchProfile() async {
    fetches++;
    if (fetchFailure != null) throw fetchFailure!;
    return Profile(
      id: 'user-1',
      name: 'Test',
      email: 'test@example.org',
      avatar: withAvatar
          ? AvatarMetadata(
              contentType: 'image/png',
              sizeBytes: 10,
              width: 1,
              height: 1,
              updatedAt: DateTime.utc(2026, 12, 30),
            )
          : null,
    );
  }

  @override
  Future<Uint8List?> downloadAvatar() async {
    downloads++;
    if (avatarFailure != null) throw avatarFailure!;
    return Uint8List(10);
  }
}

class _FakeMenuRepo extends Fake implements MenuRepository {
  int loads = 0;
  MenuFailure? failure;

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    loads++;
    if (failure != null) throw failure!;
    return MenuCatalog(
      generatedAt: DateTime.utc(2026, 12, 30),
      groups: const [],
    );
  }
}

class _FakeHomeRepo extends Fake implements HomeRepository {
  int loads = 0;
  HomeFailure? failure;

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    loads++;
    if (failure != null) throw failure!;
    return HomeFeed(generatedAt: DateTime.utc(2026, 12, 30), widgets: const []);
  }
}

void main() {
  final session = SessionGeneration.capture('user-1', 'session-1', 'user-1')!;
  SessionRequestScope execution() => SessionRequestScope(
    session: session,
    cancellationToken: CancellationToken(),
    canSend: () => true,
  );

  test(
    'syncs profile, avatar, menu and home in order and tolerates avatar 503',
    () async {
      final profile = _FakeProfileRepo(withAvatar: true)
        ..avatarFailure = const StorageUnavailableFailure();
      final menu = _FakeMenuRepo();
      final home = _FakeHomeRepo();
      final module = AppConfigSyncModule(
        profileRepository: profile,
        refreshMenu: () => menu.loadMenu(forceRefresh: true),
        refreshHome: () => home.loadHome(forceRefresh: true),
      );

      expect(module.featured, isTrue);
      expect(module.iconSlug, 'settings');
      expect(module.hasPendingChanges(session), isFalse);

      await module.sync(execution());
      expect(profile.fetches, 1);
      expect(profile.downloads, 1);
      expect(menu.loads, 1);
      expect(home.loads, 1);
    },
  );

  test('skips avatar download when profile has no avatar', () async {
    final profile = _FakeProfileRepo(withAvatar: false);
    final menu = _FakeMenuRepo();
    final home = _FakeHomeRepo();
    final module = AppConfigSyncModule(
      profileRepository: profile,
      refreshMenu: () => menu.loadMenu(forceRefresh: true),
      refreshHome: () => home.loadHome(forceRefresh: true),
    );

    await module.sync(execution());
    expect(profile.downloads, 0);
    expect(menu.loads, 1);
    expect(home.loads, 1);
  });

  test('aborts before menu/home on profile auth/offline failure and prioritizes errors', () async {
    final profile = _FakeProfileRepo()
      ..fetchFailure = const ConnectionFailedFailure();
    final menu = _FakeMenuRepo();
    final home = _FakeHomeRepo();
    final module = AppConfigSyncModule(
      profileRepository: profile,
      refreshMenu: () => menu.loadMenu(forceRefresh: true),
      refreshHome: () => home.loadHome(forceRefresh: true),
    );

    await expectLater(
      module.sync(execution()),
      throwsA(isA<SyncOfflineFailure>()),
    );
    expect(menu.loads, 0);
    expect(home.loads, 0);

    profile.fetchFailure = null;
    menu.failure = const MenuRateLimitedFailure(
      retryAfter: Duration(seconds: 5),
    );
    home.failure = const HomeUnauthorizedFailure();
    await expectLater(
      module.sync(execution()),
      throwsA(isA<SyncUnauthorizedFailure>()),
    );
  });

  test('maps Menu/Home 5xx unavailability to SyncServerFailure when online and SyncOfflineFailure when offline', () async {
    var offline = false;
    final profile = _FakeProfileRepo();
    final menu = _FakeMenuRepo()..failure = const MenuUnavailableFailure();
    final home = _FakeHomeRepo();
    final module = AppConfigSyncModule(
      profileRepository: profile,
      refreshMenu: () => menu.loadMenu(forceRefresh: true),
      refreshHome: () => home.loadHome(forceRefresh: true),
      isServerOffline: () => offline,
    );

    await expectLater(
      module.sync(execution()),
      throwsA(isA<SyncServerFailure>()),
    );

    offline = true;
    await expectLater(
      module.sync(execution()),
      throwsA(isA<SyncOfflineFailure>()),
    );
  });
}
