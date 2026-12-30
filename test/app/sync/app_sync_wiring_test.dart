import 'dart:async';

import 'package:app_flutter/app/account/account_display_name.dart';
import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/sync/catalog_refresh_coordinator.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/sync/data/repositories/default_sync_repository.dart';
import 'package:app_flutter/features/sync/sync.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_avatar_services.dart';

class _HomeRepository extends Fake implements HomeRepository {
  HomeFeed? _cached;

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async =>
      _cached = HomeFeed(generatedAt: DateTime.utc(2026), widgets: const []);

  @override
  HomeFeed? readCachedHome() => _cached;

  @override
  Stream<HomeFeed?> watchHome() => const Stream.empty();
}

class _MenuRepository extends Fake implements MenuRepository {
  int loads = 0;
  MenuCatalog? _cached;

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    loads++;
    return _cached = MenuCatalog(
      generatedAt: DateTime.utc(2026),
      groups: const [
        MenuGroup(
          id: 'work',
          title: 'Work',
          order: 0,
          items: [
            MenuItem(
              featureId: 'tasks',
              title: 'Tasks',
              icon: 'tasks',
              order: 0,
            ),
          ],
        ),
      ],
    );
  }

  @override
  MenuCatalog? readCachedMenu() => _cached;

  @override
  Stream<MenuCatalog?> watchMenu() => const Stream.empty();
}

class _Module implements SyncModule {
  _Module(this.id, {this.featured = false});
  @override
  final String id;
  @override
  final bool featured;
  final gate = Completer<void>();
  final changes = StreamController<bool>.broadcast();
  int calls = 0;
  bool pending = false;

  @override
  String get iconSlug => 'settings';
  @override
  String? get title => null;
  @override
  String? get scope => null;
  @override
  bool hasPendingChanges(SessionGeneration session) => pending;
  @override
  Stream<bool> watchPendingChanges(SessionGeneration session) => changes.stream;

  @override
  Future<void> sync(SessionRequestScope execution) async {
    calls++;
    await gate.future;
    execution.checkCurrent();
    pending = false;
    changes.add(false);
  }
}

void main() {
  testWidgets(
    'initial checkpoint includes a closed Menu and opening a pending feature does not wait',
    (tester) async {
      final auth = FakeAuthRepository();
      final home = _HomeRepository();
      final menu = _MenuRepository();
      final refresh = CatalogRefreshCoordinator(
        homeRepository: home,
        menuRepository: menu,
      );
      final primary = _Module(appConfigSyncModuleId, featured: true);
      final feature = _Module('tasks');
      final sync = DefaultSyncRepository(
        modules: [primary, feature],
        currentSession: () {
          final session = auth.currentSession;
          return SessionGeneration.capture(
            session?.user.id,
            session?.sessionId,
            session?.user.id,
          );
        },
        sessionChanges: auth.watchSession().map<void>((_) {}),
        initiallyForeground: false,
      );
      addTearDown(primary.changes.close);
      addTearDown(feature.changes.close);
      addTearDown(sync.dispose);
      final container = GetIt.asNewInstance()
        ..registerSingleton<ThemeViewModel>(ThemeViewModel())
        ..registerSingleton<AccountDisplayName>(AccountDisplayName())
        ..registerSingleton<AuthRepository>(auth)
        ..registerFactory<AuthViewModel>(() => AuthViewModel(auth))
        ..registerFactory<ProfileViewModel>(createFakeProfileViewModel)
        ..registerSingleton<HomeRepository>(home)
        ..registerSingleton<MenuRepository>(menu)
        ..registerSingleton<CatalogRefreshCoordinator>(refresh)
        ..registerSingleton<SyncRepository>(sync);
      final opened = <String>[];
      final app = await prepareApp(
        container,
        onOpenFeature: (item) async => opened.add(item.featureId),
      );
      try {
        await tester.pumpWidget(app);
        await auth.login(
          email: 'fixture@example.org',
          password: 'fixture-password',
        );
        await tester.pumpAndSettle();

        expect(menu.loads, 1);
        expect(sync.currentSnapshots.first.lastSyncedAt, isNotNull);
        expect(primary.calls, 0);

        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();
        expect(menu.loads, 1);
        feature.pending = true;
        feature.changes.add(true);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tasks'));
        await tester.pump();
        expect(opened, ['tasks']);
        expect(feature.calls, 1);

        var completed = false;
        final request = sync
            .beforeRequest(
              HttpRequest(
                method: HttpMethod.get,
                path: '/tasks',
                syncModuleId: 'tasks',
              ),
            )
            .then((_) => completed = true);
        await tester.pump();
        expect(completed, isFalse);
        feature.gate.complete();
        await request;
        expect(completed, isTrue);
        expect(feature.calls, 1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        app.session!.dispose();
        await container.reset();
      }
    },
  );
}
