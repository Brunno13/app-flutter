import 'dart:convert';
import 'dart:io';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/repositories/quarkus_auth_repository.dart';
import 'package:app_flutter/shared/data/network/dio_http_transport.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/loopback_server.dart';

const successBody = '''
{
  "accessToken": "opaque-fixture-access-token",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "user": {
    "id": "f2b4538e-fdb5-4a53-95b0-aa19e064ad55",
    "name": "Test User",
    "email": "tester@example.org",
    "roles": ["USER"]
  }
}
''';

Future<LoopbackServer> serverResponding(
  int status, {
  String body = '{}',
  String? retryAfter,
  Duration delay = Duration.zero,
}) async {
  return LoopbackServer.start(
    handler: (request) async {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      request.response.statusCode = status;
      if (retryAfter != null) {
        request.response.headers.set('retry-after', retryAfter);
      }
      request.response
        ..headers.contentType = ContentType.json
        ..write(body);
      await request.response.close();
    },
  );
}

QuarkusAuthRepository repositoryFor(
  LoopbackServer server, {
  Duration? timeout,
}) {
  return QuarkusAuthRepository(
    DioHttpTransport(baseUrl: Uri.parse(server.origin)),
    timeout: timeout,
  );
}

Future<AuthFailure> loginFailure(
  int status, {
  String? retryAfter,
  String body = '{}',
}) async {
  final server = await serverResponding(
    status,
    body: body,
    retryAfter: retryAfter,
  );
  addTearDown(server.stop);
  try {
    await repositoryFor(server)
        .login(email: 'tester@example.org', password: 'fixture-password');
    throw StateError('expected an AuthFailure');
  } on AuthFailure catch (error) {
    return error;
  }
}

void main() {
  test('login sends the published contract and returns the session', () async {
    final server = await serverResponding(200, body: successBody);
    addTearDown(server.stop);

    final session = await repositoryFor(server).login(
      email: 'tester@example.org',
      // Preserved exactly as typed, including accents and spaces.
      password: 'p@ss wörd  x',
    );

    expect(session.user.id, 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55');
    expect(session.user.name, 'Test User');
    expect(session.user.email, 'tester@example.org');
    expect(session.user.roles, ['USER']);
    expect(
      session.expiresAt.difference(session.issuedAt),
      const Duration(seconds: 900),
    );
    expect(session.isActiveAt(DateTime.now()), isTrue);

    final recorded = server.requests.single;
    expect(recorded.method, 'POST');
    expect(recorded.uri.path, '/auth/login');
    expect(recorded.headers.value('accept'), 'application/json');
    expect(
      recorded.headers.value('content-type'),
      contains('application/json'),
    );
    final sent = jsonDecode(recorded.body) as Map<String, dynamic>;
    expect(sent.keys, containsAll(<String>{'email', 'password'}));
    expect(sent['email'], 'tester@example.org');
    expect(sent['password'], 'p@ss wörd  x');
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
      final failure = await loginFailure(entry.key);
      expect(failure, entry.value, reason: 'status ${entry.key}');
    }
    // Retry-After variants of 429.
    expect(
      await loginFailure(429, retryAfter: '30'),
      const RateLimitedFailure(Duration(seconds: 30)),
    );
    expect(
      await loginFailure(429, retryAfter: 'soon'),
      const RateLimitedFailure(null),
    );
    expect(
      await loginFailure(429, retryAfter: '9999'),
      const RateLimitedFailure(null),
    );
  });

  test('rejects a successful status that deviates from 200', () async {
    final failure = await loginFailure(201, body: successBody);
    expect(failure, const UnexpectedResponseFailure());
  });

  test(
    'maps a malformed success payload to UnexpectedResponseFailure',
    () async {
      for (final body in ['{', '[]', '{"accessToken":"x"}']) {
        final failure = await loginFailure(200, body: body);
        expect(failure, const UnexpectedResponseFailure());
      }
    },
  );

  test('invalid identity or blank token never establishes a session', () async {
    for (final body in [
      successBody.replaceFirst('f2b4538e-fdb5-4a53-95b0-aa19e064ad55', '7'),
      successBody.replaceFirst('opaque-fixture-access-token', '   '),
    ]) {
      final server = await serverResponding(200, body: body);
      addTearDown(server.stop);
      final repository = repositoryFor(server);
      addTearDown(repository.dispose);
      await expectLater(
        repository.login(email: 'tester@example.org', password: 'fixture'),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
      expect(repository.currentSession, isNull);
      expect(await repository.watchSession().first, isNull);
    }
  });

  test('rejects blank credentials without contacting the server', () async {
    final server = await serverResponding(200, body: successBody);
    addTearDown(server.stop);
    final repository = repositoryFor(server);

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
    expect(server.requests, isEmpty);
  });

  test('maps a timeout to TimedOutFailure', () async {
    final server = await serverResponding(
      200,
      body: successBody,
      delay: const Duration(seconds: 2),
    );
    addTearDown(server.stop);

    await expectLater(
      repositoryFor(
        server,
        timeout: const Duration(milliseconds: 200),
      ).login(email: 'tester@example.org', password: 'fixture-password'),
      throwsA(isA<TimedOutFailure>()),
    );
  });

  test('maps an unreachable server to ConnectionFailedFailure', () async {
    final server = await serverResponding(200, body: successBody);
    final origin = server.origin;
    await server.stop();

    await expectLater(
      QuarkusAuthRepository(DioHttpTransport(baseUrl: Uri.parse(origin)))
          .login(email: 'tester@example.org', password: 'fixture-password'),
      throwsA(isA<ConnectionFailedFailure>()),
    );
  });

  test('watches the session through login and logout', () async {
    final server = await serverResponding(200, body: successBody);
    addTearDown(server.stop);
    final repository = repositoryFor(server);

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
    final server = await serverResponding(200, body: successBody);
    addTearDown(server.stop);
    final repository = repositoryFor(server);
    final session = await repository.login(
      email: 'tester@example.org',
      password: 'fixture-password',
    );

    final observed = await repository.watchSession().first;
    expect(observed, session);
  });

  test('keeps a late login response from restoring a closed session', () async {
    final server = await serverResponding(
      200,
      body: successBody,
      delay: const Duration(milliseconds: 300),
    );
    addTearDown(server.stop);
    final repository = repositoryFor(server);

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
  });

  test('supports a new login after logout', () async {
    final server = await serverResponding(200, body: successBody);
    addTearDown(server.stop);
    final repository = repositoryFor(server);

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
}
