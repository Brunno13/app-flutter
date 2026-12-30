import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache_entity.dart';
import 'package:app_flutter/features/menu/data/repositories/menu_call_credentials.dart';
import 'package:app_flutter/features/menu/data/repositories/quarkus_menu_repository.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/note/data/objectbox/note_entity.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/profile/profile.dart' as profile;
import 'package:app_flutter/features/security/data/repositories/quarkus_security_account_repository.dart';
import 'package:app_flutter/features/security/data/repositories/security_call_credentials.dart';
import 'package:app_flutter/features/security/security.dart' as security;
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/domain/network/accept_language.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart' as net;
import 'package:app_flutter/shared/domain/network/http_response.dart' as net;
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache_entity.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:mobx/mobx.dart' show asyncWhen;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/auth_api.dart';
import '../helpers/fake_avatar_services.dart';
import '../helpers/fake_profile_repository.dart';
import '../helpers/load_objectbox_library.dart';
import '../helpers/localized_app.dart';
import '../helpers/loopback_server.dart';
import '../helpers/memory_secure_storage.dart';
import '../helpers/offline_catalog_fixtures.dart';

void main() {
  profileTests();
  group("Local persistence", () {
    loadObjectBoxLibraryForTests();
    late GetIt c;
    late LoopbackServer server;
    late AuthRepository auth;
    late AuthSessionRecordStore records;
    late MenuCache menu;
    late HomeFeedCache home;
    late int status;
    late Completer<void> profileArrived;
    late Completer<void> release401;
    late bool delayedProfile;
    late DateTime absolute;
    late int rotations;
    late bool extraField;
    const error = 'FEATURE_ACCESS_DENIED';
    setUp(() async {
      final prev = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = prev);
      final dir = await Directory.systemTemp.createTemp('aft38_review_');
      addTearDown(() => dir.delete(recursive: true));
      status = 200;
      delayedProfile = false;
      profileArrived = Completer<void>();
      release401 = Completer<void>();
      rotations = 0;
      extraField = false;

      server = await LoopbackServer.start(
        handler: (req) async {
          if (delayedProfile) {
            req.response.headers.contentType = ContentType.json;
            if (req.uri.path == '/profile/me' && !profileArrived.isCompleted) {
              profileArrived.complete();
              await release401.future;
              req.response.statusCode = 401;
            } else if (req.uri.path == '/auth/refresh') {
              rotations++;
              req.response.write(
                loginBody(
                  sessionExpiresAt: absolute,
                  accessToken: 'access-fixture-$rotations',
                  refreshToken: 'rotated-fixture-refresh-0123456789-$rotations',
                ),
              );
            } else if (req.uri.path == '/auth/session') {
              req.response.write(identityBody(absolute: absolute));
            } else {
              req.response.write(
                jsonEncode({
                  'id': userIdFixture,
                  'name': 'Test User',
                  'email': 'tester@example.org',
                  'avatar': null,
                }),
              );
            }
            await req.response.close();
            return;
          }
          if (req.uri.path == '/auth/refresh') {
            final socket = await req.response.detachSocket(writeHeaders: false);
            await socket.close();
            return;
          }
          req.response.statusCode = status;
          req.response.headers.contentType = ContentType.json;
          if (status != 200) {
            req.response.write(jsonEncode({'code': error}));
          } else if (req.uri.path == '/app/menu') {
            final body = jsonDecode(
              menuFixtureJson('Saved menu'),
            ) as Map<String, dynamic>;
            if (extraField) body['refreshToken'] = 'nonsecret-fixture';
            req.response.write(jsonEncode(body));
          } else {
            final body = jsonDecode(
              homeFixtureJson('Saved feed'),
            ) as Map<String, dynamic>;
            final widget =
                (body['widgets'] as List).single as Map<String, dynamic>;
            if (extraField) {
              widget['summary'] = {
                'todayCount': 2,
                'nextTitle': {'secret': 'nonsecret-fixture'},
                'nested': {'refreshToken': 'nonsecret-fixture'},
              };
            }
            req.response.write(
              jsonEncode(req.uri.path == '/app/home' ? body : widget),
            );
          }
          await req.response.close();
        },
      );
      addTearDown(server.stop);
      final storage = MemorySecureStorage();
      final base = Uri.parse(server.origin);
      records = AuthSessionRecordStore(
        storage,
        environment: 'staging',
        baseUrl: base,
      );
      final now = DateTime.now().toUtc();
      absolute = now.add(Duration(days: 29));
      await records.save(
        seededRecord(
          accessIssuedAt: now.subtract(Duration(minutes: 25)),
          accessExpiresAt: now.subtract(Duration(minutes: 10)),
          refreshExpiresAt: now.add(Duration(days: 6)),
          sessionExpiresAt: now.add(Duration(days: 29)),
          sessionId: sessionIdFixture,
        ),
      );
      c = GetIt.asNewInstance();
      await configureDependencies(
        c,
        environment: AppEnvironment.staging,
        apiBaseUrl: server.origin,
        objectBoxDirectory: dir.path,
        secureStorage: storage,
        initialAcceptLanguage: 'en',
      );
      addTearDown(c.reset);
      auth = c<AuthRepository>();
      expect(await auth.restoreLocal(), RestoreOutcome.restored);
      menu = MenuCache(c<Store>(), environment: 'staging', baseUrl: base);
      home = HomeFeedCache(c<Store>(), environment: 'staging', baseUrl: base);
    });
    test(
      'Lost reply after complete POST must not reuse the same single-use token',
      () async {
        await auth.restore();
        final persisted = await records.load() != null;
        await auth.restore();
        final posts = server.requests
            .where((r) => r.uri.path == '/auth/refresh')
            .toList();
        expect(posts.length, 1);
        expect(persisted, false);
      },
    );
    test(
      'Language change while offline preserves already stored translations',
      () async {
        await c<MenuRepository>().loadMenu();
        await c<HomeRepository>().loadHome();
        final m = MenuViewModel(c<MenuRepository>());
        addTearDown(m.dispose);
        final h = HomeViewModel(c<HomeRepository>());
        addTearDown(h.dispose);
        menu.save(
          userId: userIdFixture,
          language: 'pt-BR',
          rawJson: menuFixtureJson('Menu PT'),
        );
        home.save(
          userId: userIdFixture,
          language: 'pt-BR',
          rawJson: homeFixtureJson('Inicio PT'),
        );
        c<AppLanguage>().update('pt-BR');
        m.invalidate(pendingReload: true);
        h.invalidate(pendingReload: true);
        expect(m.catalog!.groups.single.items.single.title, 'Menu PT');
        expect(h.feed!.widgets.single.title, 'Inicio PT');
        expect(
          [
            m.catalog != null,
            h.feed != null,
            menu.load(userIdFixture, language: 'en') != null,
            home.load(userIdFixture, language: 'en') != null,
          ],
          [true, true, true, true],
        );
      },
    );
    // Defensive test outside the documented status set for the aggregate endpoints.
    test('403 invalidates Menu and Home snapshots', () async {
      final m = MenuViewModel(c<MenuRepository>());
      addTearDown(m.dispose);
      final h = HomeViewModel(c<HomeRepository>());
      addTearDown(h.dispose);
      await m.load();
      await h.load();
      status = 403;
      await m.load(forceRefresh: true);
      await h.load(forceRefresh: true);
      expect(m.failure, isA<MenuFeatureAccessDeniedFailure>());
      expect(h.failure, isA<HomeFeatureAccessDeniedFailure>());
      expect(
        [
          m.catalog == null,
          h.feed == null,
          menu.load(userIdFixture, language: 'en') == null,
          home.load(userIdFixture, language: 'en') == null,
        ],
        [true, true, true, true],
      );
    });
    test('No unmodeled credential field persisted', () async {
      extraField = true;
      await c<MenuRepository>().loadMenu();
      expect(
        c<Store>().box<MenuCacheEntity>().getAll().single.rawJson.contains(
          'nonsecret-fixture',
        ),
        false,
      );
    });
    test('Home stores reviewed fields only on both refresh paths', () async {
      extraField = true;
      final repo = c<HomeRepository>();
      final feed = await repo.loadHome();
      expect(feed.widgets.single.summary, {'todayCount': 2});
      final box = c<Store>().box<HomeFeedCacheEntity>();
      expect(box.getAll().single.rawJson, isNot(contains('nonsecret-fixture')));
      final widget = await repo.loadWidget('tasks');
      expect(widget.summary, {'todayCount': 2});
      expect(box.getAll().single.rawJson, isNot(contains('nonsecret-fixture')));
    });

    test('Removing a persisted profile also clears the verified UI', () async {
      delayedProfile = true;
      profileArrived.complete();
      final model = c<profile.ProfileViewModel>();
      addTearDown(model.dispose);
      await model.load();
      expect(model.profile, isNotNull);
      expect(model.isServerConfirmed, isTrue);
      final removed = asyncWhen((_) => model.profile == null);
      ProfileCache(
        c<Store>(),
        environment: 'staging',
        baseUrl: Uri.parse(server.origin),
      ).clear();
      await removed.timeout(const Duration(seconds: 3));
      expect(model.isServerConfirmed, isFalse);
      expect(model.avatarBytes, isNull);
    });

    test('SSOT deletion propagates to VM and repository', () async {
      final m = MenuViewModel(c<MenuRepository>());
      addTearDown(m.dispose);
      await m.load();
      expect(m.catalog, isNotNull);
      final removed = asyncWhen((_) => m.catalog == null);
      menu.clearForUser(userIdFixture);
      await removed.timeout(const Duration(seconds: 3));
      expect(
        [
          menu.load(userIdFixture, language: 'en') == null,
          m.catalog == null,
          c<MenuRepository>().readCachedMenu() == null,
        ],
        [true, true, true],
      );
    });
    test('Late 401 from Profile should use already rotated access', () async {
      delayedProfile = true;
      final result = c<profile.ProfileRepository>().fetchProfile();
      await profileArrived.future.timeout(const Duration(seconds: 3));
      expect(await auth.restore(), RestoreOutcome.restored);
      expect(rotations, 1);
      release401.complete();
      await result;
      expect(rotations, 1);
    });
    test(
      'Widget access denied clears persisted Menu before opening that tab',
      () async {
        await c<MenuRepository>().loadMenu();
        // Mirrors App._onHomeCatalogInvalidated with Menu not mounted.
        final h = HomeViewModel(c<HomeRepository>());
        addTearDown(h.dispose);
        await h.load();
        status = 403;
        await h.retryWidget('tasks');
        expect(h.feed?.widgets ?? [], isEmpty);
        expect(home.load(userIdFixture, language: 'en'), isNull);
        expect(menu.load(userIdFixture, language: 'en') == null, true);
      },
    );
    test('401 then connection refused during rotation must not log out via Security', () async {
      await server.stop();
      final adapter = QuarkusSecurityAccountRepository(
        _ExpiredAccess(),
        auth,
        _ExpiredAccess(),
      );
      final model = security.SecurityViewModel(
        c<security.BiometricUnlockPreferences>(),
        c<security.BiometricAuthRepository>(),
        userIdFixture,
        accountRepository: adapter,
        onSessionRevoked: () => auth.logout(),
      );
      addTearDown(model.dispose);
      await model.loadSessions();
      expect(
        [
          auth.currentSession != null,
          await records.load() != null,
          model.sessionsFailure != null,
        ],
        [true, true, true],
      );
    });
    test(
      '401 then connection refused during rotation must preserve Menu',
      () async {
        await c<MenuRepository>().loadMenu();
        await server.stop();
        final adapter = QuarkusMenuRepository(
          _ExpiredAccess(),
          auth,
          _ExpiredAccess(),
          cache: menu,
        );
        final model = MenuViewModel(adapter);
        addTearDown(model.dispose);
        expect(model.catalog, isNotNull);
        await model.load(forceRefresh: true);
        expect(
          [
            auth.currentSession != null,
            await records.load() != null,
            menu.load(userIdFixture, language: 'en') != null,
            model.catalog != null,
          ],
          [true, true, true, true],
        );
      },
    );
    test('A protected write is never replayed after offline renewal', () async {
      await server.stop();
      final transport = _ExpiredAccess();
      final repo = QuarkusSecurityAccountRepository(transport, auth, transport);
      await expectLater(
        repo.revokeOtherSessions(),
        throwsA(isA<security.ConnectionFailedFailure>()),
      );
      expect(transport.calls, 1);
      expect(auth.currentSession, isNotNull);
      expect(await records.load(), isNotNull);
    });
    test('Observe note retention on logout', () async {
      await c<NotesRepository>().addNote(title: 'fixture', body: 'local');
      await auth.logout();
      expect(
        c<Store>().box<NoteEntity>().count(),
        1,
        reason: 'Characterization of AFT-26 retention policy',
      );
    });
  });
}

void profileTests() {
  for (final cached in [false, true]) {
    testWidgets(
      'No endless loader after dismissing offline failure (cached: $cached)',
      (tester) async {
        final repo = FakeProfileRepository()
          ..nextFailure = const profile.ConnectionFailedFailure();
        if (cached) {
          repo.cachedSnapshot = profile.ProfileSnapshot(
            profile: repo.profile!,
            avatarBytes: null,
          );
        }
        final model = profile.ProfileViewModel(
          repo,
          FakeAvatarImagePicker(),
          FakeAvatarImageConverter(),
          RecordingDisplayNameSink(),
        );
        addTearDown(model.dispose);
        await tester.pumpWidget(
          localizedApp(home: profile.EditProfilePage(viewModel: model)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Try again'), findsOneWidget);
        final close = find.bySemanticsLabel('Close');
        expect(close, findsOneWidget);
        await tester.tap(close);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(model.isLoading, false);
        expect(find.byType(DsLoadingIndicator), findsNothing);
        expect(find.text('Try again'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(repo.fetches, 2);
        expect(model.isServerConfirmed, isTrue);
      },
    );
  }
}

// Only the initial ordinary 401 is simulated. Rotation uses the real auth
// repository and Dio against the loopback listener stopped by the test.
class _ExpiredAccess
    implements HttpTransport, SecurityCallCredentials, MenuCallCredentials {
  @override
  String get accessToken => 'seeded-fixture-access-token';
  @override
  String get userId => userIdFixture;
  int calls = 0;
  @override
  Future<net.HttpResponse> send(net.HttpRequest request) async {
    calls++;
    throw const net.HttpFailure(401);
  }

  @override
  void dispose() {}
}
