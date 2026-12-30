import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache_entity.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache_entity.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/profile/data/persistence/profile_cache.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/features/security/domain/repositories/biometric_unlock_preferences.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/auth_api.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/load_objectbox_library.dart';
import '../helpers/loopback_server.dart';
import '../helpers/memory_secure_storage.dart';
import '../helpers/offline_catalog_fixtures.dart';

/// Minimal valid 1x1 PNG bytes used for avatar SSOT tests.
final Uint8List _samplePng = Uint8List.fromList(const <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

const String _userA = 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55';
const String _userB = 'a2b4538e-fdb5-4a53-95b0-aa19e064ad55';
const String _sessionA = '22222222-2222-4222-8222-222222222221';
const String _avatarUpdatedAt = '2026-12-29T12:00:00.000Z';

String _profileJson(String userId, String name, String email) => jsonEncode({
  'id': userId,
  'name': name,
  'email': email,
  'avatar': {
    'contentType': 'image/png',
    'sizeBytes': _samplePng.length,
    'width': 1,
    'height': 1,
    'updatedAt': _avatarUpdatedAt,
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  loadObjectBoxLibraryForTests();

  test('API -> ObjectBox SSOT -> UI works completely offline after restart (including expired access token and biometric lock) and wipes everything on 401 SESSION_REVOKED', () async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    final objectBoxDir = await Directory.systemTemp.createTemp(
      'aft38_offline_ssot_',
    );
    addTearDown(() async {
      if (objectBoxDir.existsSync()) {
        await objectBoxDir.delete(recursive: true);
      }
    });

    final storage = MemorySecureStorage();
    final now = DateTime.now().toUtc();
    final sessionExpires = now.add(const Duration(days: 30));
    var currentUserId = _userA;
    var currentSessionId = _sessionA;
    var currentName = 'Alice Offline';
    var currentEmail = 'alice@example.org';
    var menuTitle = 'Tarefas Alice';
    var homeTitle = 'Resumo Alice';

    final server = await LoopbackServer.start(
      handler: (request) async {
        final path = request.uri.path;
        if (path == '/auth/login') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            loginBody(userId: currentUserId, sessionExpiresAt: sessionExpires),
          );
        } else if (path == '/auth/session') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            identityBody(
              userId: currentUserId,
              sessionId: currentSessionId,
              absolute: sessionExpires,
            ),
          );
        } else if (path == '/profile/me') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            _profileJson(currentUserId, currentName, currentEmail),
          );
        } else if (path == '/profile/me/avatar') {
          request.response.headers.contentType = ContentType('image', 'png');
          request.response.add(_samplePng);
        } else if (path == '/app/menu') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(menuFixtureJson(menuTitle));
        } else if (path == '/app/home') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(homeFixtureJson(homeTitle));
        } else if (path == '/app/home/tasks') {
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'featureId': 'tasks',
              'title': 'Resumo Atualizado',
              'icon': 'tasks',
              'actionLabel': 'Ver tudo',
              'order': 1,
              'minAppVersion': '1.0.0',
              'status': 'OK',
              'schemaVersion': 1,
              'badgeCount': 5,
              'badgeTone': 'primary',
              'updatedAt': '2026-12-29T12:05:00Z',
              'summary': {'todayCount': 5},
            }),
          );
        } else if (path == '/auth/logout') {
          request.response.statusCode = 204;
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      },
    );
    final origin = server.origin;

    // 1. Online session populates ObjectBox SSOT (Profile, Avatar, Menu,
    // Home, Theme, Biometric unlock, Notes).
    final onlineContainer = GetIt.asNewInstance();
    await configureDependencies(
      onlineContainer,
      environment: AppEnvironment.staging,
      apiBaseUrl: origin,
      objectBoxDirectory: objectBoxDir.path,
      secureStorage: storage,
      initialAcceptLanguage: 'pt-BR',
    );
    await onlineContainer<AuthRepository>().login(
      email: currentEmail,
      password: 'fixture-password',
    );
    onlineContainer<ThemeViewModel>()
      ..bindAccount(_userA)
      ..setMode(ThemeMode.dark);
    onlineContainer<BiometricUnlockPreferences>().write(_userA, true);
    await onlineContainer<NotesRepository>().addNote(
      title: 'Offline note',
      body: 'Persisted locally',
    );

    final onlineProfile = onlineContainer<ProfileViewModel>();
    await onlineProfile.load();
    expect(onlineProfile.profile?.name, 'Alice Offline');
    expect(onlineProfile.avatarBytes, _samplePng);
    onlineProfile.dispose();

    await onlineContainer<MenuRepository>().loadMenu();
    await onlineContainer<HomeRepository>().loadHome();
    await onlineContainer<HomeRepository>().loadWidget('tasks');
    await onlineContainer.reset();

    // 2. Simulate >15 min elapsed (access token expired, refresh token still
    // valid for 7 days) AND server completely offline (stopped loopback).
    final store = AuthSessionRecordStore(
      storage,
      environment: AppEnvironment.staging.name,
      baseUrl: Uri.parse(origin),
    );
    final saved = await store.load();
    expect(saved, isNotNull);
    final expiredAccess = AuthSessionRecord(
      user: saved!.user,
      sessionId: saved.sessionId,
      accessToken: saved.accessToken,
      refreshToken: saved.refreshToken,
      accessIssuedAt: now.subtract(const Duration(minutes: 25)),
      accessExpiresAt: now.subtract(const Duration(minutes: 10)),
      refreshExpiresAt: now.add(const Duration(days: 7)),
      sessionExpiresAt: sessionExpires,
    );
    await store.save(expiredAccess);
    await server.stop();

    // 3. Cold start completely offline: prepareApp finishes immediately,
    // preserves session/refreshToken, locks biometrics, restores dark theme,
    // and hydrates Profile, Avatar, Menu, Home, and Notes from ObjectBox!
    final offlineContainer = GetIt.asNewInstance();
    addTearDown(offlineContainer.reset);
    await configureDependencies(
      offlineContainer,
      environment: AppEnvironment.staging,
      apiBaseUrl: origin,
      objectBoxDirectory: objectBoxDir.path,
      secureStorage: storage,
      initialAcceptLanguage: 'pt-BR',
    );

    final app = await prepareApp(offlineContainer);
    addTearDown(() {
      app.session?.dispose();
      app.biometricGate?.dispose();
    });
    await Future<void>.delayed(Duration.zero);

    expect(app.session?.isAuthenticated, isTrue);
    expect(app.themeViewModel.themeMode, ThemeMode.dark);
    expect(app.biometricGate?.isLocked, isTrue);

    // Background restore hits pre-transmission UnavailableFailure and must
    // preserve both the session and the persisted refresh token.
    expect(
      await offlineContainer<AuthRepository>().restore(),
      RestoreOutcome.unconfirmed,
    );
    expect(app.session?.isAuthenticated, isTrue);
    expect(await store.load(), isNotNull);

    // ProfileViewModel hydrates name, email and avatar from ObjectBox SSOT
    // immediately and retains them even when network fetch fails offline.
    final offlineProfile = offlineContainer<ProfileViewModel>();
    addTearDown(offlineProfile.dispose);
    expect(offlineProfile.profile?.name, 'Alice Offline');
    expect(offlineProfile.profile?.email, 'alice@example.org');
    expect(offlineProfile.avatarBytes, _samplePng);
    await offlineProfile.load();
    expect(offlineProfile.profile?.name, 'Alice Offline');
    expect(offlineProfile.avatarBytes, _samplePng);
    expect(offlineProfile.failure, isNotNull);

    // MenuViewModel hydrates saved catalog from ObjectBox SSOT offline.
    final offlineMenu = MenuViewModel(offlineContainer<MenuRepository>());
    addTearDown(offlineMenu.dispose);
    expect(
      offlineMenu.catalog?.groups.single.items.single.title,
      'Tarefas Alice',
    );
    await offlineMenu.load();
    expect(
      offlineMenu.catalog?.groups.single.items.single.title,
      'Tarefas Alice',
    );
    expect(offlineMenu.failure, isA<MenuUnavailableFailure>());

    // HomeViewModel hydrates saved feed (including single-widget update) from
    // ObjectBox SSOT offline.
    final offlineHome = HomeViewModel(offlineContainer<HomeRepository>());
    addTearDown(offlineHome.dispose);
    expect(offlineHome.feed?.widgets.single.title, 'Resumo Atualizado');
    await offlineHome.load();
    expect(offlineHome.feed?.widgets.single.title, 'Resumo Atualizado');
    expect(offlineHome.failure, isA<HomeUnavailableFailure>());

    // Notes remain readable and writable offline within the renewal window.
    final notes = offlineContainer<NotesRepository>();
    expect((await notes.watchNotes().first).single.title, 'Offline note');

    // 4. Reconnect with a server returning 401 SESSION_REVOKED: wipes
    // SecureStorage and every ObjectBox cache of the account.
    await offlineContainer.reset();

    final revokedServer = await LoopbackServer.start(
      handler: (request) async {
        request.response.statusCode = 401;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Revoked"}',
        );
        await request.response.close();
      },
    );
    addTearDown(revokedServer.stop);

    final revokedStore = AuthSessionRecordStore(
      storage,
      environment: AppEnvironment.staging.name,
      baseUrl: Uri.parse(revokedServer.origin),
    );
    await revokedStore.save(
      AuthSessionRecord(
        user: saved.user,
        sessionId: saved.sessionId,
        accessToken: saved.accessToken,
        refreshToken: saved.refreshToken,
        accessIssuedAt: now.subtract(const Duration(minutes: 1)),
        accessExpiresAt: now.add(const Duration(minutes: 14)),
        refreshExpiresAt: now.add(const Duration(days: 7)),
        sessionExpiresAt: sessionExpires,
      ),
    );

    final revokedContainer = GetIt.asNewInstance();
    addTearDown(revokedContainer.reset);
    await configureDependencies(
      revokedContainer,
      environment: AppEnvironment.staging,
      apiBaseUrl: revokedServer.origin,
      objectBoxDirectory: objectBoxDir.path,
      secureStorage: storage,
      initialAcceptLanguage: 'pt-BR',
    );
    // Seed ObjectBox caches under the new server origin so we verify full wipe.
    final obStore = revokedContainer<Store>();
    final originUri = Uri.parse(revokedServer.origin);
    ProfileCache(
      obStore,
      environment: AppEnvironment.staging.name,
      baseUrl: originUri,
    ).saveProfile(
      Profile(
        id: _userA,
        name: 'Alice',
        email: 'alice@example.org',
        avatar: null,
      ),
    );
    MenuCache(
      obStore,
      environment: AppEnvironment.staging.name,
      baseUrl: originUri,
    ).save(
      userId: _userA,
      language: 'pt-BR',
      rawJson: menuFixtureJson('Tarefas'),
    );
    HomeFeedCache(
      obStore,
      environment: AppEnvironment.staging.name,
      baseUrl: originUri,
    ).save(
      userId: _userA,
      language: 'pt-BR',
      rawJson: homeFixtureJson('Resumo'),
    );

    final revokedApp = await prepareApp(revokedContainer);
    addTearDown(() {
      revokedApp.session?.dispose();
      revokedApp.biometricGate?.dispose();
    });
    // Wait for background restore to receive 401 SESSION_REVOKED.
    expect(
      await revokedContainer<AuthRepository>().restore(),
      RestoreOutcome.needsLogin,
    );
    await Future<void>.delayed(Duration.zero);

    expect(revokedApp.session?.isAuthenticated, isFalse);
    expect(await revokedStore.load(), isNull);
    expect(
      ProfileCache(
        obStore,
        environment: AppEnvironment.staging.name,
        baseUrl: originUri,
      ).loadProfile(_userA),
      isNull,
    );
    expect(
      MenuCache(
        obStore,
        environment: AppEnvironment.staging.name,
        baseUrl: originUri,
      ).load(_userA, language: 'pt-BR'),
      isNull,
    );
    expect(
      HomeFeedCache(
        obStore,
        environment: AppEnvironment.staging.name,
        baseUrl: originUri,
      ).load(_userA, language: 'pt-BR'),
      isNull,
    );
  });

  test('MenuCache and HomeFeedCache isolate users and languages and recover cleanly from corrupted JSON', () async {
    final dir = await Directory.systemTemp.createTemp('aft38_cache_iso_');
    final store = Store(getObjectBoxModel(), directory: dir.path);
    addTearDown(() async {
      store.close();
      if (dir.existsSync()) await dir.delete(recursive: true);
    });
    final baseUrl = Uri.parse('https://api.example.org');
    final menuCache = MenuCache(
      store,
      environment: 'staging',
      baseUrl: baseUrl,
    );
    final homeCache = HomeFeedCache(
      store,
      environment: 'staging',
      baseUrl: baseUrl,
    );

    menuCache.save(
      userId: _userA,
      language: 'pt-BR',
      rawJson: menuFixtureJson('Tarefas PT'),
    );
    menuCache.save(
      userId: _userA,
      language: 'en',
      rawJson: menuFixtureJson('Tasks EN'),
    );
    menuCache.save(
      userId: _userB,
      language: 'pt-BR',
      rawJson: menuFixtureJson('Tarefas B'),
    );
    expect(
      menuCache
          .load(_userA, language: 'pt-BR')
          ?.groups
          .single
          .items
          .single
          .title,
      'Tarefas PT',
    );
    expect(
      menuCache.load(_userA, language: 'en')?.groups.single.items.single.title,
      'Tasks EN',
    );
    expect(
      menuCache
          .load(_userB, language: 'pt-BR')
          ?.groups
          .single
          .items
          .single
          .title,
      'Tarefas B',
    );

    // Corrupted JSON is rejected and removed cleanly.
    final menuBox = store.box<MenuCacheEntity>();
    final menuRow = menuBox.getAll().singleWhere(
      (row) => row.userId == _userA && row.language == 'pt-BR',
    );
    menuRow.rawJson = '{corrupt';
    menuBox.put(menuRow);
    expect(menuCache.load(_userA, language: 'pt-BR'), isNull);

    homeCache.save(
      userId: _userA,
      language: 'pt-BR',
      rawJson: homeFixtureJson('Resumo PT'),
    );
    homeCache.save(
      userId: _userB,
      language: 'pt-BR',
      rawJson: homeFixtureJson('Resumo B'),
    );
    expect(
      homeCache.load(_userA, language: 'pt-BR')?.widgets.single.title,
      'Resumo PT',
    );
    final homeBox = store.box<HomeFeedCacheEntity>();
    final homeRow = homeBox.getAll().singleWhere(
      (row) => row.userId == _userA && row.language == 'pt-BR',
    );
    homeRow.rawJson = '{corrupt';
    homeBox.put(homeRow);
    expect(homeCache.load(_userA, language: 'pt-BR'), isNull);
    expect(
      homeCache.load(_userB, language: 'pt-BR')?.widgets.single.title,
      'Resumo B',
    );

    menuCache.clearForUser(_userB);
    expect(menuCache.load(_userB, language: 'pt-BR'), isNull);
    expect(menuCache.load(_userA, language: 'en'), isNotNull);

    homeCache.clear();
    expect(homeCache.load(_userB, language: 'pt-BR'), isNull);
  });

  test('SessionController stays authenticated offline after access expiry without infinite renew loop and renews once online', () async {
    var now = DateTime.utc(2026, 12, 29, 12, 0);
    final auth = FakeAuthRepository();
    final controller = SessionController(auth, now: () => now);
    addTearDown(controller.dispose);

    AuthSession makeSession(DateTime issued) => AuthSession(
      user: AuthUser(
        id: _userA,
        name: 'Alice',
        email: 'alice@example.org',
        roles: const ['USER'],
      ),
      sessionId: _sessionA,
      issuedAt: issued,
      expiresAt: issued.add(const Duration(minutes: 15)),
      refreshExpiresAt: issued.add(const Duration(days: 7)),
      sessionExpiresAt: issued.add(const Duration(days: 30)),
    );

    final initial = makeSession(now);
    auth.emit(initial);
    await Future<void>.delayed(Duration.zero);
    expect(controller.isAuthenticated, isTrue);

    // Simulate offline renewal: renew() returns offline without discarding
    // currentSession.
    final offlineAuth = _OfflineRenewFakeAuth(initial);
    final offlineController = SessionController(offlineAuth, now: () => now);
    addTearDown(offlineController.dispose);
    offlineAuth.emit(initial);
    await Future<void>.delayed(Duration.zero);

    now = now.add(const Duration(minutes: 20));
    offlineController.revalidate();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(offlineAuth.renewCalls, 1);
    expect(offlineController.isRenewing, isFalse);
    expect(offlineController.isAuthenticated, isTrue);

    // When connectivity returns on next resume, revalidate() renews once.
    final renewed = makeSession(now);
    offlineAuth.nextRenewed = renewed;
    offlineController.revalidate();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(offlineAuth.renewCalls, 2);
    expect(offlineController.session, renewed);
    expect(offlineController.isAuthenticated, isTrue);

    // After the 7-day renewal window expires, session is no longer authenticated.
    now = now.add(const Duration(days: 8));
    expect(offlineController.isAuthenticated, isFalse);
  });
}

class _OfflineRenewFakeAuth extends FakeAuthRepository {
  _OfflineRenewFakeAuth(AuthSession initial) {
    currentSession = initial;
  }

  int renewCalls = 0;
  AuthSession? nextRenewed;

  @override
  Future<RenewalOutcome> renew() async {
    renewCalls++;
    final next = nextRenewed;
    if (next != null) {
      nextRenewed = null;
      emit(next);
      return RenewalOutcome.renewed;
    }
    // Pre-transmission offline failure keeps currentSession intact.
    return RenewalOutcome.offline;
  }
}
