import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_cache.dart';
import 'package:app_flutter/features/auth/data/persistence/login_profile_entity.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/auth_api.dart';
import '../../../../helpers/load_objectbox_library.dart';
import '../../../../helpers/memory_secure_storage.dart';

/// Holds the login response until released; every other route answers an
/// empty 204 so the logout path completes while the login is in flight.
class GatedLoginTransport implements HttpTransport {
  final Completer<HttpResponse> _loginGate = Completer<HttpResponse>();
  int loginRequests = 0;

  @override
  Future<HttpResponse> send(HttpRequest request) {
    if (request.path == '/auth/login') {
      loginRequests++;
      return _loginGate.future;
    }
    return Future.value(
      const HttpResponse(statusCode: 204, headers: {}, bodyBytes: <int>[]),
    );
  }

  void releaseLogin(HttpResponse response) => _loginGate.complete(response);

  @override
  void dispose() {}
}

void main() {
  loadObjectBoxLibraryForTests();

  late FakeAuthApi api;
  late Directory storeDirectory;
  late Store store;
  late MemorySecureStorage storage;
  late AuthSessionRecordStore recordStore;
  late LoginProfileCache cache;
  late QuarkusAuthRepository repository;

  setUp(() async {
    api = await FakeAuthApi.start();
    storeDirectory = await Directory.systemTemp.createTemp(
      'auth_profile_cache',
    );
    store = Store(getObjectBoxModel(), directory: storeDirectory.path);
    storage = MemorySecureStorage();
    final baseUrl = Uri.parse(api.origin);
    recordStore = AuthSessionRecordStore(
      storage,
      environment: 'test',
      baseUrl: baseUrl,
    );
    cache = LoginProfileCache(store, environment: 'test', baseUrl: baseUrl);
    repository = QuarkusAuthRepository(
      DioHttpTransport(baseUrl: baseUrl),
      recordStore,
      profileCache: cache,
    );
  });

  tearDown(() async {
    repository.dispose();
    store.close();
    await api.stop();
    await storeDirectory.delete(recursive: true);
  });

  test('a confirmed login caches the display data of the account', () async {
    final session = await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );

    final cached = cache.load(userIdFixture);
    expect(cached, isNotNull);
    expect(cached!.userId, session.user.id);
    expect(cached.name, session.user.name);
    expect(cached.email, session.user.email);
    // The cache surface accepts display fields only; the credential pair
    // stays in secure storage and never reaches this entity.
  });

  test('a rejected login caches nothing', () async {
    api.loginResponse = const ScriptedResponse(401);

    await expectLater(
      repository.login(email: 'tester@example.org', password: 'wrong'),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    expect(cache.load(userIdFixture), isNull);
  });

  test('restore refreshes the cached display data', () async {
    final now = DateTime.now().toUtc();
    final absolute = now.add(const Duration(days: 30));
    // A stale display row from a previous start.
    cache.save(
      userId: 'stale-user',
      name: 'Stale User',
      email: 'stale@example.org',
    );
    await recordStore.save(
      seededRecord(
        accessIssuedAt: now.subtract(const Duration(minutes: 5)),
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        refreshExpiresAt: now.add(const Duration(days: 7)),
        sessionExpiresAt: absolute,
      ),
    );
    api.sessionFallback = ScriptedResponse(
      200,
      body: identityBody(absolute: absolute),
    );

    final outcome = await repository.restore();
    expect(outcome, RestoreOutcome.restored);

    final cached = cache.load(userIdFixture);
    expect(cached, isNotNull);
    expect(cached!.userId, userIdFixture);
    expect(cached.name, 'Test User');
    expect(cached.email, 'tester@example.org');
  });

  test('logout erases the cached display data', () async {
    await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );
    expect(cache.load(userIdFixture), isNotNull);

    final outcome = await repository.logout();
    expect(outcome.local, LocalCleanup.cleared);
    expect(outcome.remote, Revocation.confirmed);
    expect(cache.load(userIdFixture), isNull);
  });

  test('logout erases the cached data even without network', () async {
    await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );
    expect(cache.load(userIdFixture), isNotNull);

    // The server goes away before the revocation request.
    await api.stop();
    final outcome = await repository.logout();
    expect(outcome.local, LocalCleanup.cleared);
    expect(outcome.remote, Revocation.unconfirmed);
    expect(cache.load(userIdFixture), isNull);
  });

  test('an account switch replaces the cached display data', () async {
    await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );
    expect(cache.load(userIdFixture)!.userId, userIdFixture);
    await repository.logout();
    expect(cache.load(userIdFixture), isNull);

    final otherId = 'a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d';
    final absolute = DateTime.now().toUtc().add(const Duration(days: 30));
    api.loginResponse = ScriptedResponse(
      200,
      body: loginBody(userId: otherId, sessionExpiresAt: absolute),
    );
    api.sessionFallback = ScriptedResponse(
      200,
      body: identityBody(userId: otherId, absolute: absolute),
    );

    await repository.login(
      email: 'other@example.org',
      password: 'fixture-password',
    );
    expect(cache.load(userIdFixture), isNull);
    final cached = cache.load(otherId)!;
    expect(cached.userId, otherId);
    // Exactly one row survives: the previous account never reappears.
    expect(
      store
          .box<LoginProfileEntity>()
          .query(LoginProfileEntity_.scope.equals(cached.scope))
          .build()
          .find(),
      hasLength(1),
    );
  });

  test('a late login write never recreates the cache after sign-out', () async {
    final gated = GatedLoginTransport();
    final lateRepository = QuarkusAuthRepository(
      gated,
      recordStore,
      profileCache: cache,
    );
    addTearDown(lateRepository.dispose);

    // The login is in flight when the sign-out happens.
    final login = lateRepository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );
    final outcome = await lateRepository.logout();
    expect(outcome.local, LocalCleanup.cleared);
    expect(cache.load(userIdFixture), isNull);

    // The delayed reply arrives after the session is already closed.
    final absolute = DateTime.now().toUtc().add(const Duration(days: 30));
    gated.releaseLogin(
      HttpResponse(
        statusCode: 200,
        headers: {},
        bodyBytes: utf8.encode(loginBody(sessionExpiresAt: absolute)),
      ),
    );
    await expectLater(login, throwsA(isA<CancelledFailure>()));
    expect(cache.load(userIdFixture), isNull);
  });

  test(
    'failed profile erasure is reported and retried on anonymous restart',
    () async {
      await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      store.close();
      final result = await repository.logout();
      expect(result.local, LocalCleanup.cleared);
      expect(result.profileCleared, isFalse);
      store = Store(getObjectBoxModel(), directory: storeDirectory.path);
      final endpoint = Uri.parse(api.origin);
      final reopened = LoginProfileCache(
        store,
        environment: 'test',
        baseUrl: endpoint,
      );
      expect(reopened.load(userIdFixture), isNotNull);
      final restarted = QuarkusAuthRepository(
        DioHttpTransport(baseUrl: endpoint),
        recordStore,
        profileCache: reopened,
      );
      addTearDown(restarted.dispose);
      expect(await restarted.restore(), RestoreOutcome.needsLogin);
      expect(reopened.load(userIdFixture), isNull);
    },
  );
}
