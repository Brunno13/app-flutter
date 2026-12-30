import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/auth_api.dart';
import '../../../../helpers/memory_secure_storage.dart';

late MemorySecureStorage storage;
late FakeAuthApi api;
late AuthSessionRecordStore recordStore;
late QuarkusAuthRepository repository;

QuarkusAuthRepository buildRepository({Duration? timeout}) =>
    QuarkusAuthRepository(
      DioHttpTransport(baseUrl: Uri.parse(api.origin)),
      recordStore,
      timeout: timeout,
    );

String storageKey() => '$sessionKeyPrefix:test:${api.origin}';

Future<void> seed(AuthSessionRecord record) => recordStore.save(record);

/// Establishes a confirmed session the way a new start would: seeds the
/// stored record, verifies it through the session endpoint and publishes
/// it, so `renew()` has a current session to work with.
Future<AuthSession> establish({
  String? sessionId,
  DateTime? refreshExpiresAt,
}) async {
  final now = DateTime.now().toUtc();
  final absolute = now.add(const Duration(days: 30));
  await seed(
    seededRecord(
      accessIssuedAt: now.subtract(const Duration(minutes: 1)),
      accessExpiresAt: now.add(const Duration(minutes: 14)),
      refreshExpiresAt: refreshExpiresAt ?? now.add(const Duration(days: 7)),
      sessionExpiresAt: absolute,
      sessionId: sessionId,
    ),
  );
  api.queueSession(
    ScriptedResponse(
      200,
      body: identityBody(
        absolute: absolute,
        sessionId: sessionId ?? sessionIdFixture,
      ),
    ),
  );
  await repository.restore();
  return repository.currentSession!;
}

void main() {
  setUp(() async {
    storage = MemorySecureStorage();
    api = await FakeAuthApi.start();
    recordStore = AuthSessionRecordStore(
      storage,
      environment: 'test',
      baseUrl: Uri.parse(api.origin),
    );
    repository = buildRepository();
    addTearDown(api.stop);
    addTearDown(repository.dispose);
  });

  group('login', () {
    test('sends the published contract and persists the full record', () async {
      final session = await repository.login(
        email: 'tester@example.org',
        // Preserved exactly as typed, including accents and spaces.
        password: 'p@ss wörd  x',
      );

      expect(session.user.id, userIdFixture);
      expect(session.user.name, 'Test User');
      expect(session.user.email, 'tester@example.org');
      expect(session.user.roles, ['USER']);
      expect(
        session.expiresAt.difference(session.issuedAt),
        const Duration(seconds: 900),
      );
      expect(session.refreshExpiresAt.isAfter(session.expiresAt), isTrue);
      expect(
        session.sessionExpiresAt.isAfter(session.refreshExpiresAt),
        isTrue,
      );
      expect(session.isActiveAt(DateTime.now()), isTrue);
      expect(session.isRenewableAt(DateTime.now()), isTrue);
      expect(session.sessionId, sessionIdFixture);
      expect(api.sessionCalls, 1);

      final recorded = api.server.requests.first;
      expect(recorded.method, 'POST');
      expect(recorded.uri.path, '/auth/login');
      expect(recorded.headers.value('accept'), 'application/json');
      expect(recorded.headers.value('cache-control'), 'no-store');
      expect(recorded.headers.value('pragma'), 'no-cache');
      expect(recorded.headers.value('authorization'), isNull);
      expect(
        recorded.headers.value('content-type'),
        contains('application/json'),
      );
      final sent = jsonDecode(recorded.body) as Map<String, dynamic>;
      expect(sent.keys, containsAll(<String>{'email', 'password'}));
      expect(sent['email'], 'tester@example.org');
      expect(sent['password'], 'p@ss wörd  x');

      // The record is persisted under the environment/base-URL key.
      final stored = await recordStore.load();
      expect(stored, isNotNull);
      expect(stored!.accessToken, accessTokenFixture);
      expect(stored.refreshToken, refreshTokenFixture);
      expect(stored.sessionId, sessionIdFixture);
      expect(storage.values.keys.toList(), [storageKey()]);
    });

    // Status-to-failure mapping as a map, not a record table: record
    // literals in this file trip the pinned SAST engine's Dart grammar
    // (opengrep 2.1.0 reports a parse error and the gate blocks on it).
    test('maps every documented status onto a typed failure', () async {
      const expectations = <int, AuthFailure>{
        400: InvalidRequestFailure(),
        401: InvalidCredentialsFailure(),
        403: PermissionDeniedFailure(),
        404: UnexpectedResponseFailure(),
        429: RateLimitedFailure(null),
        500: ServiceUnavailableFailure(),
        503: ServiceUnavailableFailure(),
      };
      for (final entry in expectations.entries) {
        api.loginResponse = ScriptedResponse(entry.key);
        final failure = await _loginFailure();
        expect(failure, entry.value, reason: 'status ${entry.key}');
      }
      // Retry-After variants of 429.
      api.loginResponse = const ScriptedResponse(429, retryAfter: '30');
      expect(
        await _loginFailure(),
        const RateLimitedFailure(Duration(seconds: 30)),
      );
      api.loginResponse = const ScriptedResponse(429, retryAfter: 'soon');
      expect(await _loginFailure(), const RateLimitedFailure(null));
      api.loginResponse = const ScriptedResponse(429, retryAfter: '9999');
      expect(await _loginFailure(), const RateLimitedFailure(null));
    });

    test('rejects a successful status that deviates from 200', () async {
      api.loginResponse = const ScriptedResponse(201);
      expect(await _loginFailure(), const UnexpectedResponseFailure());
    });

    test(
      'maps a malformed success payload to UnexpectedResponseFailure',
      () async {
        for (final body in ['{', '[]', '{"accessToken":"x"}']) {
          api.loginResponse = ScriptedResponse(200, body: body);
          expect(await _loginFailure(), const UnexpectedResponseFailure());
        }
      },
    );

    test(
      'invalid identity or blank token never establishes a session',
      () async {
        for (final body in [
          loginBody().replaceFirst(userIdFixture, '7'),
          loginBody().replaceFirst(accessTokenFixture, '   '),
        ]) {
          api.loginResponse = ScriptedResponse(200, body: body);
          await expectLater(
            repository.login(email: 'tester@example.org', password: 'fixture'),
            throwsA(isA<UnexpectedResponseFailure>()),
          );
          expect(repository.currentSession, isNull);
          expect(await repository.watchSession().first, isNull);
          // A rejected login persists nothing.
          expect(storage.values, isEmpty);
        }
      },
    );

    test('rejects blank credentials without contacting the server', () async {
      await expectLater(
        repository.login(email: '', password: 'fixture-password'),
        throwsA(isA<InvalidRequestFailure>()),
      );
      await expectLater(
        repository.login(email: 'tester@example.org', password: ''),
        throwsA(isA<InvalidRequestFailure>()),
      );
      // Whitespace-only values satisfy neither contract field, and the
      // server counts attempts before checking the password: they must not
      // reach it either.
      await expectLater(
        repository.login(email: '   ', password: 'fixture-password'),
        throwsA(isA<InvalidRequestFailure>()),
      );
      await expectLater(
        repository.login(email: 'tester@example.org', password: '\t\n '),
        throwsA(isA<InvalidRequestFailure>()),
      );
      expect(api.server.requests, isEmpty);
    });

    test('maps a timeout to TimedOutFailure', () async {
      api.loginResponse = const ScriptedResponse(
        200,
        delay: Duration(seconds: 2),
      );
      await expectLater(
        buildRepository(timeout: const Duration(milliseconds: 200))
            .login(email: 'tester@example.org', password: 'fixture-password'),
        throwsA(isA<TimedOutFailure>()),
      );
    });

    test('maps an unreachable server to ConnectionFailedFailure', () async {
      final origin = api.origin;
      await api.stop();
      await expectLater(
        QuarkusAuthRepository(
          DioHttpTransport(baseUrl: Uri.parse(origin)),
          recordStore,
        ).login(email: 'tester@example.org', password: 'fixture-password'),
        throwsA(isA<ConnectionFailedFailure>()),
      );
    });

    test('rejects the login when the record cannot be persisted', () async {
      storage.writeError = StateError('storage unavailable');
      await expectLater(
        repository.login(email: 'tester@example.org', password: 'fixture'),
        throwsA(isA<SecureStorageFailure>()),
      );
      expect(repository.currentSession, isNull);
      expect(await repository.watchSession().first, isNull);
    });
  });

  group('session stream', () {
    test('watches the session through login and logout', () async {
      final emissions = <AuthSession?>[];
      final subscription = repository.watchSession().listen(emissions.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(emissions, [null]);

      final session = await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      await pumpEventQueue();
      expect(emissions, [null, session]);

      await repository.logout();
      await pumpEventQueue();
      expect(emissions.last, isNull);
    });

    test('replays the current session to late listeners', () async {
      await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      final observed = await repository.watchSession().first;
      expect(observed, repository.currentSession);
    });

    test(
      'keeps a late login response from restoring a closed session',
      () async {
        api.loginResponse = ScriptedResponse(
          200,
          body: loginBody(),
          delay: const Duration(milliseconds: 300),
        );
        final emissions = <AuthSession?>[];
        final subscription = repository.watchSession().listen(emissions.add);
        addTearDown(subscription.cancel);

        final inFlight = repository.login(
          email: 'tester@example.org',
          password: 'fixture-password',
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await repository.logout();

        await expectLater(inFlight, throwsA(isA<CancelledFailure>()));
        await pumpEventQueue();
        // The session never became visible: only the initial and logout states.
        expect(emissions, [null, null]);
      },
    );

    test('supports a new login after logout', () async {
      final first = await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      await repository.logout();
      final second = await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );

      expect(first, isNotNull);
      expect(second.user, first.user);
    });
  });

  group('restore', () {
    test('stays anonymous when no record exists', () async {
      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      expect(api.sessionCalls, 0);
    });

    test('discards a corrupted record and requires login', () async {
      await storage.write(storageKey(), '{"corrupted":true}');
      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
    });

    test('requires login beyond the renewal window', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(days: 8)),
          accessExpiresAt: now.subtract(const Duration(days: 8)),
          refreshExpiresAt: now.subtract(const Duration(days: 1)),
          sessionExpiresAt: now.add(const Duration(days: 29)),
        ),
      );
      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      // The unusable record is removed.
      expect(storage.values, isEmpty);
      expect(api.sessionCalls, 0);
    });

    test('requires login when the absolute session deadline passed', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(days: 31)),
          accessExpiresAt: now.subtract(const Duration(days: 31)),
          refreshExpiresAt: now.subtract(const Duration(days: 30)),
          sessionExpiresAt: now.subtract(const Duration(days: 1)),
        ),
      );
      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(storage.values, isEmpty);
    });

    test('confirms a valid access with the session endpoint', () async {
      final now = DateTime.now().toUtc();
      final absolute = now.add(const Duration(days: 30));
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: absolute,
        ),
      );
      api.queueSession(
        ScriptedResponse(200, body: identityBody(absolute: absolute)),
      );

      expect(await repository.restore(), RestoreOutcome.restored);
      final session = repository.currentSession;
      expect(session, isNotNull);
      expect(session!.user.id, userIdFixture);
      expect(session.isActiveAt(DateTime.now()), isTrue);
      expect(session.sessionId, sessionIdFixture);
      expect(api.sessionCalls, 1);
      expect(api.refreshCalls, 0);

      // The read carried the Bearer of the stored access, only here.
      final recorded = api.server.requests.single;
      expect(recorded.method, 'GET');
      expect(recorded.uri.path, '/auth/session');
      expect(
        recorded.headers.value('authorization'),
        'Bearer seeded-fixture-access-token',
      );

      // The confirmed session identifier is bound to the record.
      final stored = await recordStore.load();
      expect(stored!.sessionId, sessionIdFixture);
      expect(stored.accessToken, 'seeded-fixture-access-token');
    });

    test('rejects a divergent user identity', () async {
      final now = DateTime.now().toUtc();
      final absolute = now.add(const Duration(days: 30));
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: absolute,
        ),
      );
      api.queueSession(
        ScriptedResponse(
          200,
          body: identityBody(
            userId: 'a2b4538e-fdb5-4a53-95b0-aa19e064ad55',
            absolute: absolute,
          ),
        ),
      );

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
    });

    test('rejects a divergent session identifier', () async {
      final now = DateTime.now().toUtc();
      final absolute = now.add(const Duration(days: 30));
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: absolute,
          sessionId: '33333333-3333-4333-8333-333333333333',
        ),
      );
      api.queueSession(
        ScriptedResponse(200, body: identityBody(absolute: absolute)),
      );

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(storage.values, isEmpty);
    });

    test('rejects a divergent absolute deadline', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      api.queueSession(
        ScriptedResponse(
          200,
          body: identityBody(absolute: now.add(const Duration(days: 29))),
        ),
      );

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(storage.values, isEmpty);
    });

    test('renews an expired access once and then verifies', () async {
      final now = DateTime.now().toUtc();
      final absolute = now.add(const Duration(days: 30));
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(hours: 2)),
          // Expired access, eligible renewal.
          accessExpiresAt: now.subtract(const Duration(hours: 1)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: absolute,
        ),
      );
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
            sessionExpiresAt: absolute,
          ),
        ),
      );
      api.queueSession(
        ScriptedResponse(200, body: identityBody(absolute: absolute)),
      );

      expect(await repository.restore(), RestoreOutcome.restored);
      expect(api.refreshCalls, 1);
      expect(api.sessionCalls, 1);
      final session = repository.currentSession!;
      expect(session.isActiveAt(DateTime.now()), isTrue);
      expect(session.sessionId, sessionIdFixture);

      // The rotated pair replaced the stored one.
      final stored = await recordStore.load();
      expect(stored!.accessToken, rotatedAccessToken);
      expect(stored.refreshToken, rotatedRefreshToken);

      // The identity read used the rotated credential.
      final reads = api.server.requests.where(
        (request) => request.uri.path == '/auth/session',
      );
      expect(
        reads.single.headers.value('authorization'),
        '$bearerScheme $rotatedAccessToken',
      );
    });

    test('renews once on a session 401 and repeats the read once', () async {
      final now = DateTime.now().toUtc();
      final absolute = now.add(const Duration(days: 30));
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: absolute,
        ),
      );
      api.queueSession(const ScriptedResponse(401));
      api.queueSession(
        ScriptedResponse(200, body: identityBody(absolute: absolute)),
      );
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
            sessionExpiresAt: absolute,
          ),
        ),
      );

      expect(await repository.restore(), RestoreOutcome.restored);
      expect(api.refreshCalls, 1);
      // The safe read repeated exactly once.
      expect(api.sessionCalls, 2);
    });

    test('discards the pair when the exchange is refused', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      api.queueSession(const ScriptedResponse(401));
      api.queueRefresh(const ScriptedResponse(401));

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
      // One exchange, refused: the read is not repeated and no chain forms.
      expect(api.refreshCalls, 1);
      expect(api.sessionCalls, 1);
    });

    test(
      'discards the pair when the renewed access is still rejected',
      () async {
        final now = DateTime.now().toUtc();
        final absolute = now.add(const Duration(days: 30));
        await seed(
          seededRecord(
            accessIssuedAt: now.subtract(const Duration(minutes: 1)),
            accessExpiresAt: now.add(const Duration(minutes: 14)),
            refreshExpiresAt: now.add(const Duration(days: 7)),
            sessionExpiresAt: absolute,
          ),
        );
        // The exchange succeeds, but the safe read is rejected again: the
        // rejection is persistent and requires a new login.
        api.queueSession(const ScriptedResponse(401));
        api.queueSession(const ScriptedResponse(401));
        api.queueRefresh(
          ScriptedResponse(
            200,
            body: loginBody(
              accessToken: rotatedAccessToken,
              refreshToken: rotatedRefreshToken,
              sessionExpiresAt: absolute,
            ),
          ),
        );

        expect(await repository.restore(), RestoreOutcome.needsLogin);
        expect(repository.currentSession, isNull);
        expect(storage.values, isEmpty);
        // No renewal chain: one exchange, the safe read repeated once, then
        // stop.
        expect(api.refreshCalls, 1);
        expect(api.sessionCalls, 2);
      },
    );

    test('clears the state on a session 404', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      api.queueSession(const ScriptedResponse(404));

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
      expect(api.refreshCalls, 0);
    });

    test('keeps the record unconfirmed on a 403', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      api.queueSession(const ScriptedResponse(403));

      expect(await repository.restore(), RestoreOutcome.unconfirmed);
      expect(repository.currentSession, isNull);
      // The record survives: no renewal and no automatic retry on 403.
      expect(await recordStore.load(), isNotNull);
      expect(api.refreshCalls, 0);
      expect(api.sessionCalls, 1);
    });

    test(
      'keeps the record unconfirmed while the query is unavailable',
      () async {
        final now = DateTime.now().toUtc();
        await seed(
          seededRecord(
            accessIssuedAt: now.subtract(const Duration(minutes: 1)),
            accessExpiresAt: now.add(const Duration(minutes: 14)),
            refreshExpiresAt: now.add(const Duration(days: 7)),
            sessionExpiresAt: now.add(const Duration(days: 30)),
          ),
        );
        api.sessionFallback = const ScriptedResponse(500);

        expect(await repository.restore(), RestoreOutcome.unconfirmed);
        expect(repository.currentSession, isNull);
        expect(await recordStore.load(), isNotNull);
        expect(api.refreshCalls, 0);
      },
    );

    test('keeps the record unconfirmed on a storage read failure', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      storage.readError = StateError('storage unavailable');

      expect(await repository.restore(), RestoreOutcome.unconfirmed);
      expect(repository.currentSession, isNull);
      // The record is untouched for a later start.
      storage.readError = null;
      expect(await recordStore.load(), isNotNull);
    });
  });

  group('renewal', () {
    test(
      'publishes the rotated pair and persists it before publishing',
      () async {
        const confirmedSession = '33333333-3333-4333-8333-333333333333';
        final now = DateTime.now().toUtc();
        final established = await establish(sessionId: confirmedSession);
        final seededRefresh = established.refreshExpiresAt;
        api.queueRefresh(
          ScriptedResponse(
            200,
            body: loginBody(
              accessToken: rotatedAccessToken,
              refreshToken: rotatedRefreshToken,
              // A new effective renewal deadline; the absolute one is fixed.
              refreshExpiresAt: now.add(const Duration(days: 8)),
              sessionExpiresAt: established.sessionExpiresAt,
            ),
          ),
        );

        expect(await repository.renew(), RenewalOutcome.renewed);
        final renewed = repository.currentSession;
        expect(renewed, isNotNull);
        expect(renewed!.isActiveAt(DateTime.now()), isTrue);
        expect(renewed.isRenewableAt(DateTime.now()), isTrue);
        // Rotation keeps the same server-side session.
        expect(renewed.sessionId, confirmedSession);
        expect(renewed.sessionExpiresAt, established.sessionExpiresAt);
        expect(renewed.refreshExpiresAt, isNot(seededRefresh));

        final stored = await recordStore.load();
        expect(stored!.accessToken, rotatedAccessToken);
        expect(stored.refreshToken, rotatedRefreshToken);
        expect(stored.sessionId, confirmedSession);

        // The exchange carried the stored refresh token, never a Bearer.
        final exchanges = api.server.requests.where(
          (request) => request.uri.path == '/auth/refresh',
        );
        expect(exchanges.single.headers.value('authorization'), isNull);
        final sent = jsonDecode(exchanges.single.body) as Map<String, dynamic>;
        expect(sent.keys.toList(), ['refreshToken']);
        expect(sent['refreshToken'], 'seeded-fixture-refresh-token-0123456789');
      },
    );

    test('shares one exchange between concurrent renewals', () async {
      final original = await establish();
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            sessionExpiresAt: original.sessionExpiresAt,
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
          ),
          delay: const Duration(milliseconds: 200),
        ),
      );

      // Two callers wait for the same single operation.
      final first = repository.renew();
      final second = repository.renew();
      final results = await Future.wait([first, second]);

      expect(api.refreshCalls, 1);
      expect(results, [RenewalOutcome.renewed, RenewalOutcome.renewed]);
      expect(repository.currentSession, isNotNull);
    });

    test('discards the pair when the exchange response is lost', () async {
      // The server may already have consumed the token when the client
      // gives up: re-sending it would revoke the active chain. The short
      // budget applies to the exchange; the login itself is fast.
      final lost = buildRepository(timeout: const Duration(milliseconds: 200));
      addTearDown(lost.dispose);
      await lost.login(email: 'tester@example.org', password: 'fixture');
      api.queueRefresh(
        const ScriptedResponse(200, delay: Duration(seconds: 2)),
      );

      expect(await lost.renew(), RenewalOutcome.ended);

      // Exactly one exchange reached the server: the token was never resent.
      expect(api.refreshCalls, 1);
      expect(lost.currentSession, isNull);
      // The local pair is discarded and a later restore requires login.
      expect(storage.values, isEmpty);
      expect(await lost.restore(), RestoreOutcome.needsLogin);
    });

    test('discards the pair on a 500 without repeating the exchange', () async {
      await establish();
      api.queueRefresh(const ScriptedResponse(500));

      expect(await repository.renew(), RenewalOutcome.ended);
      expect(api.refreshCalls, 1);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
    });

    test('discards the pair on an invalid rotation payload', () async {
      await establish();
      // The old token may be consumed: an unreadable rotation is treated
      // like a lost response.
      api.queueRefresh(const ScriptedResponse(200, body: '{"partial":true}'));

      expect(await repository.renew(), RenewalOutcome.ended);
      expect(api.refreshCalls, 1);
      expect(storage.values, isEmpty);
    });

    test(
      'discards the pair when the rotation belongs to another user',
      () async {
        final original = await establish();
        api.queueRefresh(
          ScriptedResponse(
            200,
            body: loginBody(
              sessionExpiresAt: original.sessionExpiresAt,
              userId: 'a2b4538e-fdb5-4a53-95b0-aa19e064ad55',
            ),
          ),
        );

        expect(await repository.renew(), RenewalOutcome.ended);
        expect(repository.currentSession, isNull);
        expect(storage.values, isEmpty);
      },
    );

    test('discards the pair when the rotation cannot be persisted', () async {
      final original = await establish();
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            sessionExpiresAt: original.sessionExpiresAt,
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
          ),
        ),
      );
      // The exchange succeeded but the pair cannot be stored: it is
      // discarded instead of published.
      storage.writeError = StateError('storage unavailable');

      expect(await repository.renew(), RenewalOutcome.ended);
      expect(repository.currentSession, isNull);
      storage.writeError = null;
      expect(storage.values, isEmpty);
    });

    test('clears the session when the renewal window closed', () async {
      final now = DateTime.now().toUtc();
      // A confirmed session whose renewal deadline closes while the app
      // holds it: the next renewal finds the window shut.
      await establish(
        refreshExpiresAt: now.add(const Duration(milliseconds: 50)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(await repository.renew(), RenewalOutcome.ended);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
      expect(api.refreshCalls, 0);
    });

    test('a closed session never becomes active again', () async {
      final original = await establish();
      // A renewal is in flight when the user signs out; the rotation
      // response arrives after the session is closed.
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            sessionExpiresAt: original.sessionExpiresAt,
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
          ),
          delay: const Duration(milliseconds: 300),
        ),
      );
      api.logoutResponse = const ScriptedResponse(204);

      final inFlight = repository.renew();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await repository.logout(), LogoutOutcome.revoked);
      expect(await inFlight, RenewalOutcome.superseded);

      // No rotated pair resurfaced and the restore stays anonymous.
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
      expect(await repository.restore(), RestoreOutcome.needsLogin);
    });
  });

  group('logout', () {
    test('revokes on the server once and clears everything', () async {
      await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      api.logoutResponse = const ScriptedResponse(204);

      expect(await repository.logout(), LogoutOutcome.revoked);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);

      final recorded = api.server.requests.last;
      expect(recorded.method, 'POST');
      expect(recorded.uri.path, '/auth/logout');
      expect(
        recorded.headers.value('authorization'),
        'Bearer $accessTokenFixture',
      );
      expect(recorded.headers.value('cache-control'), 'no-store');
    });

    test(
      'reports unconfirmed when the server rejects the revocation',
      () async {
        await repository.login(
          email: 'tester@example.org',
          password: 'fixture-password',
        );
        api.logoutResponse = const ScriptedResponse(401);

        expect(await repository.logout(), LogoutOutcome.unconfirmed);
        // The local state is cleared even without a confirmation.
        expect(repository.currentSession, isNull);
        expect(storage.values, isEmpty);
        // The token is not kept to retry later.
        expect(api.logoutCalls, 1);
      },
    );

    test('clears locally when the server cannot be reached', () async {
      await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      await api.stop();

      expect(await repository.logout(), LogoutOutcome.unconfirmed);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
    });

    test('is a local no-op without a session', () async {
      expect(
        await repository.logout(),
        const LogoutOutcome(Revocation.notApplicable, LocalCleanup.cleared),
      );
      expect(api.logoutCalls, 0);
      expect(api.server.requests, isEmpty);
    });
  });

  group('cross-cutting', () {
    test('the Bearer travels only to protected operations', () async {
      // A full cycle over one server: sign in, a fresh start verifies the
      // persisted session, then the user signs out.
      await repository.login(
        email: 'tester@example.org',
        password: 'fixture-password',
      );
      final stored = (await recordStore.load())!;
      api.queueSession(
        ScriptedResponse(
          200,
          body: identityBody(absolute: stored.sessionExpiresAt),
        ),
      );
      api.logoutResponse = const ScriptedResponse(204);

      final restarted = buildRepository();
      addTearDown(restarted.dispose);
      expect(await restarted.restore(), RestoreOutcome.restored);
      expect(await restarted.logout(), LogoutOutcome.revoked);

      for (final request in api.server.requests) {
        final protected =
            request.uri.path == '/auth/session' ||
            request.uri.path == '/auth/logout';
        expect(
          request.headers.value('authorization'),
          protected ? isNotNull : isNull,
          reason: request.uri.path,
        );
      }
    });
  });

  group('handleSessionRevoked (v1.6.0 SESSION_REVOKED)', () {
    test('clears active session without calling logout and ignores stale bearer token', () async {
      final emitted = <AuthSession?>[];
      final sub = repository.watchSession().listen(emitted.add);
      addTearDown(sub.cancel);

      await establish();
      expect(repository.currentSession, isNotNull);
      final activeToken = repository.sameApiAccessToken;
      final logoutCallsBefore = api.logoutCalls;

      // A late response from a previous session must not kill the new one.
      await repository.handleSessionRevoked(bearerToken: 'stale-other-token');
      expect(repository.currentSession, isNotNull);

      // Matching token immediately clears session, storage and emits null.
      await repository.handleSessionRevoked(bearerToken: activeToken);
      await Future<void>.delayed(Duration.zero);

      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
      expect(api.logoutCalls, logoutCallsBefore);
      expect(emitted.last, isNull);
    });

    test('restore breaks immediately on 401 SESSION_REVOKED without calling refresh', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 1)),
          accessExpiresAt: now.add(const Duration(minutes: 14)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      api.queueSession(
        const ScriptedResponse(
          401,
          body: '{"title":"Unauthorized","status":401,"code":"SESSION_REVOKED","detail":"Session is no longer active"}',
        ),
      );

      expect(await repository.restore(), RestoreOutcome.needsLogin);
      expect(api.refreshCalls, 0);
      expect(repository.currentSession, isNull);
      expect(storage.values, isEmpty);
    });

    test('restoreLocal hydrates renewable session offline without HTTP and rejects expired records', () async {
      final now = DateTime.now().toUtc();
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(minutes: 20)),
          accessExpiresAt: now.subtract(const Duration(minutes: 5)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        ),
      );

      expect(await repository.restoreLocal(), RestoreOutcome.restored);
      expect(repository.currentSession, isNotNull);
      expect(api.sessionCalls, 0);
      expect(api.refreshCalls, 0);

      // Expired beyond refresh window discards and returns needsLogin.
      final expiredRepo = buildRepository();
      addTearDown(expiredRepo.dispose);
      await seed(
        seededRecord(
          accessIssuedAt: now.subtract(const Duration(days: 10)),
          accessExpiresAt: now.subtract(const Duration(days: 9, hours: 23)),
          refreshExpiresAt: now.subtract(const Duration(days: 1)),
          sessionExpiresAt: now.add(const Duration(days: 20)),
        ),
      );
      expect(await expiredRepo.restoreLocal(), RestoreOutcome.needsLogin);
      expect(expiredRepo.currentSession, isNull);
      expect(await recordStore.load(), isNull);
    });

    test('preserves refreshToken and session on pre-transmission failures (UnavailableFailure & connect TimeoutFailure) and succeeds once online', () async {
      final now = DateTime.now().toUtc();
      final initial = seededRecord(
        sessionId: sessionIdFixture,
        accessIssuedAt: now.subtract(const Duration(minutes: 20)),
        accessExpiresAt: now.subtract(const Duration(minutes: 5)),
        refreshExpiresAt: now.add(const Duration(days: 7)),
        sessionExpiresAt: now.add(const Duration(days: 30)),
      );
      await seed(initial);

      final transport = _ScriptedFailureTransport();
      final repo = QuarkusAuthRepository(transport, recordStore);
      addTearDown(repo.dispose);

      expect(await repo.restoreLocal(), RestoreOutcome.restored);
      expect(repo.currentSession, isNotNull);

      // 1. UnavailableFailure (no network / DNS) preserves refreshToken.
      transport.nextFailure = const net.UnavailableFailure(beforeSend: true);
      expect(await repo.renew(), RenewalOutcome.offline);
      expect(repo.currentSession, isNotNull);
      expect((await recordStore.load())?.refreshToken, initial.refreshToken);

      // 2. Connection timeout (beforeSend: true, e.g. 5G without VPN)
      // preserves refreshToken and session.
      transport.nextFailure = const net.TimeoutFailure(beforeSend: true);
      expect(await repo.restore(), RestoreOutcome.unconfirmed);
      expect(repo.currentSession, isNotNull);
      expect((await recordStore.load())?.refreshToken, initial.refreshToken);

      // 3. Once online, the preserved single-use refresh token rotates
      // cleanly and confirms the session.
      transport.nextFailure = null;
      transport.delegate = DioHttpTransport(baseUrl: Uri.parse(api.origin));
      addTearDown(() => transport.delegate!.dispose());
      api.queueRefresh(
        ScriptedResponse(
          200,
          body: loginBody(
            accessToken: rotatedAccessToken,
            refreshToken: rotatedRefreshToken,
            refreshExpiresAt: now.add(const Duration(days: 7)),
            sessionExpiresAt: initial.sessionExpiresAt,
          ),
        ),
      );
      api.queueSession(
        ScriptedResponse(
          200,
          body: identityBody(
            sessionId: initial.sessionId!,
            absolute: initial.sessionExpiresAt,
          ),
        ),
      );

      expect(await repo.restore(), RestoreOutcome.restored);
      expect(repo.currentSession, isNotNull);
      expect((await recordStore.load())?.refreshToken, rotatedRefreshToken);
      expect(api.refreshCalls, 1);
    });

    test(
      'concurrent restore and renew share one single refresh exchange',
      () async {
        final now = DateTime.now().toUtc();
        final initial = seededRecord(
          sessionId: sessionIdFixture,
          accessIssuedAt: now.subtract(const Duration(minutes: 20)),
          accessExpiresAt: now.subtract(const Duration(minutes: 5)),
          refreshExpiresAt: now.add(const Duration(days: 7)),
          sessionExpiresAt: now.add(const Duration(days: 30)),
        );
        await seed(initial);
        expect(await repository.restoreLocal(), RestoreOutcome.restored);

        api.queueRefresh(
          ScriptedResponse(
            200,
            delay: const Duration(milliseconds: 80),
            body: loginBody(
              accessToken: rotatedAccessToken,
              refreshToken: rotatedRefreshToken,
              refreshExpiresAt: now.add(const Duration(days: 7)),
              sessionExpiresAt: initial.sessionExpiresAt,
            ),
          ),
        );
        api.queueSession(
          ScriptedResponse(
            200,
            body: identityBody(
              sessionId: initial.sessionId!,
              absolute: initial.sessionExpiresAt,
            ),
          ),
        );

        final results = await Future.wait<Object?>([
          repository.restore(),
          repository.renew(),
        ]);
        expect(results[0], RestoreOutcome.restored);
        expect(results[1], RenewalOutcome.renewed);
        expect(api.refreshCalls, 1);
      },
    );
  });
}

class _ScriptedFailureTransport implements HttpTransport {
  net.NetworkFailure? nextFailure;
  HttpTransport? delegate;

  @override
  Future<HttpResponse> send(HttpRequest request) {
    final failure = nextFailure;
    if (failure != null) return Future<HttpResponse>.error(failure);
    return delegate!.send(request);
  }

  @override
  void dispose() {}
}

Future<AuthFailure> _loginFailure() async {
  try {
    await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );
    throw StateError('expected an AuthFailure');
  } on AuthFailure catch (error) {
    return error;
  }
}
