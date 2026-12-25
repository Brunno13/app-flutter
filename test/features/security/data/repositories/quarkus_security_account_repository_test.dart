import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart' as auth;
import 'package:app_flutter/features/security/data/mappers/active_sessions_mapper.dart';
import 'package:app_flutter/features/security/data/repositories/quarkus_security_account_repository.dart';
import 'package:app_flutter/features/security/data/repositories/security_call_credentials.dart';
import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';

class _ScriptedTransport implements HttpTransport {
  final List<HttpRequest> requests = [];
  final List<Object> replies = [];

  @override
  Future<HttpResponse> send(HttpRequest request) async {
    requests.add(request);
    final reply = replies.removeAt(0);
    if (reply is Exception) throw reply;
    return reply as HttpResponse;
  }

  @override
  void dispose() {}
}

class _FakeCredentials implements SecurityCallCredentials {
  @override
  String? accessToken = 'token-1';

  @override
  String? userId = 'user-1';
}

auth.AuthSession _session({required bool active}) {
  final now = DateTime.now().toUtc();
  return auth.AuthSession(
    user: auth.AuthUser(
      id: 'user-1',
      name: 'Test User',
      email: 'tester@example.org',
      roles: const ['USER'],
    ),
    sessionId: '11111111-1111-4111-8111-111111111111',
    issuedAt: now.subtract(const Duration(minutes: 20)),
    expiresAt: active
        ? now.add(const Duration(minutes: 10))
        : now.subtract(const Duration(minutes: 1)),
    refreshExpiresAt: now.add(const Duration(days: 7)),
    sessionExpiresAt: now.add(const Duration(days: 30)),
  );
}

HttpResponse _jsonResponse(int status, Object body) => HttpResponse(
  statusCode: status,
  headers: const {
    'content-type': ['application/json'],
  },
  bodyBytes: utf8.encode(jsonEncode(body)),
);

void main() {
  group('SecurityPasswordPolicy', () {
    test('enforces Unicode code points, UTF-8 bytes and no trim', () {
      expect(
        SecurityPasswordPolicy.validate(
          currentPassword: 'old-password-1234',
          newPassword: '',
        )?.issue,
        PasswordPolicyIssue.empty,
      );
      expect(
        SecurityPasswordPolicy.validate(
          currentPassword: 'old-password-1234',
          newPassword: 'short-password',
        )?.issue,
        PasswordPolicyIssue.tooShort,
      );
      expect(
        SecurityPasswordPolicy.validate(
          currentPassword: 'same-password-123',
          newPassword: 'same-password-123',
        )?.issue,
        PasswordPolicyIssue.sameAsCurrent,
      );
      // 19 emojis = 76 UTF-8 bytes (> 72) even though only 19 code points.
      expect(
        SecurityPasswordPolicy.validate(
          currentPassword: 'old-password-1234',
          newPassword: List.filled(19, '🔐').join(),
        )?.issue,
        PasswordPolicyIssue.tooLong,
      );
      // Leading/trailing spaces count verbatim.
      expect(
        SecurityPasswordPolicy.validate(
          currentPassword: 'old-password-1234',
          newPassword: ' 1234567890123 ',
        ),
        isNull,
      );
    });
  });

  group('ActiveSessionsMapper', () {
    test('parses, allows null userAgent and orders newest first', () {
      final list = ActiveSessionsMapper.parseList(
        jsonEncode({
          'sessions': [
            {
              'id': '22222222-2222-4222-8222-222222222222',
              'current': false,
              'userAgent': null,
              'ipAddress': '192.168.1.20',
              'createdAt': '2026-12-20T10:00:00.000Z',
              'lastUsedAt': '2026-12-21T10:00:00.000Z',
              'expiresAt': '2027-01-20T10:00:00.000Z',
            },
            {
              'id': '11111111-1111-4111-8111-111111111111',
              'current': true,
              'userAgent': 'okhttp/4.9.2',
              'ipAddress': '192.168.1.10',
              'createdAt': '2026-12-22T10:00:00.000Z',
              'lastUsedAt': '2026-12-23T10:00:00.000Z',
              'expiresAt': '2027-01-22T10:00:00.000Z',
            },
          ],
        }),
      );
      expect(list.length, 2);
      expect(list.first.current, isTrue);
      expect(list.last.userAgent, isNull);
    });

    test('keeps current session first even when another session is newer', () {
      final list = ActiveSessionsMapper.parseList(
        jsonEncode({
          'sessions': [
            {
              'id': '33333333-3333-4333-8333-333333333333',
              'current': false,
              'userAgent': 'bruno-runtime/4.4.0',
              'ipAddress': '192.168.31.169',
              'createdAt': '2026-12-20T10:00:00.000Z',
              'lastUsedAt': '2026-12-24T12:00:00.000Z',
              'expiresAt': '2027-01-20T10:00:00.000Z',
            },
            {
              'id': '11111111-1111-4111-8111-111111111111',
              'current': true,
              'userAgent': 'iPhone de Brunno (iOS 27.2)',
              'ipAddress': '192.168.31.169',
              'createdAt': '2026-12-20T10:00:00.000Z',
              'lastUsedAt': '2026-12-24T11:54:00.000Z',
              'expiresAt': '2027-01-20T10:00:00.000Z',
            },
            {
              'id': '22222222-2222-4222-8222-222222222222',
              'current': false,
              'userAgent': 'bruno-runtime/4.4.0',
              'ipAddress': '192.168.31.169',
              'createdAt': '2026-12-20T10:00:00.000Z',
              'lastUsedAt': '2026-12-23T09:00:00.000Z',
              'expiresAt': '2027-01-20T10:00:00.000Z',
            },
          ],
        }),
      );
      expect(list.map((s) => s.id).toList(), [
        '11111111-1111-4111-8111-111111111111',
        '33333333-3333-4333-8333-333333333333',
        '22222222-2222-4222-8222-222222222222',
      ]);
    });

    test('rejects invalid UUID and calendar rollover dates', () {
      expect(
        () => ActiveSessionsMapper.parseList(
          jsonEncode({
            'sessions': [
              {
                'id': 'not-a-uuid',
                'current': true,
                'userAgent': 'app',
                'ipAddress': '127.0.0.1',
                'createdAt': '2026-12-22T10:00:00.000Z',
                'lastUsedAt': '2026-12-23T10:00:00.000Z',
                'expiresAt': '2027-01-22T10:00:00.000Z',
              },
            ],
          }),
        ),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
      expect(
        () => ActiveSessionsMapper.parseList(
          jsonEncode({
            'sessions': [
              {
                'id': '11111111-1111-4111-8111-111111111111',
                'current': true,
                'userAgent': 'app',
                'ipAddress': '127.0.0.1',
                'createdAt': '2026-02-30T10:00:00.000Z',
                'lastUsedAt': '2026-12-23T10:00:00.000Z',
                'expiresAt': '2027-01-22T10:00:00.000Z',
              },
            ],
          }),
        ),
        throwsA(isA<UnexpectedResponseFailure>()),
      );
    });
  });

  group('QuarkusSecurityAccountRepository', () {
    late _ScriptedTransport transport;
    late FakeAuthRepository authRepo;
    late _FakeCredentials credentials;
    late QuarkusSecurityAccountRepository repo;

    setUp(() {
      transport = _ScriptedTransport();
      authRepo = FakeAuthRepository();
      credentials = _FakeCredentials();
      authRepo.emit(_session(active: true));
      repo = QuarkusSecurityAccountRepository(transport, authRepo, credentials);
    });

    test('listSessions retries once after renewal on 401', () async {
      authRepo.renewalSession = _session(active: true);
      transport.replies.addAll([
        const net.HttpFailure(401),
        _jsonResponse(200, {'sessions': []}),
      ]);

      final result = await repo.listSessions();
      expect(result, isEmpty);
      expect(transport.requests.length, 2);
      expect(transport.requests.first.path, '/auth/sessions');
    });

    test(
      'revokeSession rejects invalid UUID locally and sends DELETE',
      () async {
        await expectLater(
          () => repo.revokeSession('bad-id'),
          throwsA(isA<InvalidSessionIdFailure>()),
        );
        expect(transport.requests, isEmpty);

        transport.replies.add(
          const HttpResponse(statusCode: 204, headers: {}, bodyBytes: []),
        );
        await repo.revokeSession('22222222-2222-4222-8222-222222222222');
        expect(transport.requests.single.method, HttpMethod.delete);
        expect(
          transport.requests.single.path,
          '/auth/sessions/22222222-2222-4222-8222-222222222222',
        );
      },
    );

    test('revokeOtherSessions sends includeCurrent=false', () async {
      transport.replies.add(
        const HttpResponse(statusCode: 204, headers: {}, bodyBytes: []),
      );
      await repo.revokeOtherSessions();
      expect(transport.requests.single.method, HttpMethod.delete);
      expect(transport.requests.single.path, '/auth/sessions');
      expect(transport.requests.single.queryParameters, {
        'includeCurrent': 'false',
      });
    });

    test('changePassword preserves verbatim passwords and maps 429', () async {
      transport.replies.add(
        const net.HttpFailure(429, retryAfter: Duration(seconds: 30)),
      );
      await expectLater(
        () => repo.changePassword(
          currentPassword: ' old-pass ',
          newPassword: ' new-strong-password-123 ',
        ),
        throwsA(
          isA<PasswordRateLimitedFailure>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 30),
          ),
        ),
      );
      expect(jsonDecode(transport.requests.single.body!), {
        'currentPassword': ' old-pass ',
        'newPassword': ' new-strong-password-123 ',
      });
    });

    test('401 on changePassword probes /auth/session and reports incorrect password on 200', () async {
      transport.replies.addAll([
        const net.HttpFailure(401),
        _jsonResponse(200, {'authenticated': true}),
      ]);
      await expectLater(
        () => repo.changePassword(
          currentPassword: 'wrong-password',
          newPassword: 'brand-new-strong-password',
        ),
        throwsA(isA<IncorrectCurrentPasswordFailure>()),
      );
      expect(transport.requests.length, 2);
      expect(transport.requests.first.path, '/auth/password');
      expect(transport.requests.last.path, '/auth/session');
      expect(authRepo.renewals, 0);
    });

    test('401 on changePassword with clock skew renews when /auth/session returns 401', () async {
      // Local session still looks active (clock skew), yet server rejects JWT.
      authRepo.emit(_session(active: true));
      authRepo.renewalSession = _session(active: true);
      transport.replies.addAll([
        const net.HttpFailure(401),
        const net.HttpFailure(401),
      ]);
      await expectLater(
        () => repo.changePassword(
          currentPassword: 'old-password',
          newPassword: 'brand-new-strong-password',
        ),
        throwsA(isA<SessionRenewedRetryFailure>()),
      );
      expect(authRepo.renewals, 1);
      expect(transport.requests.length, 2);
      expect(transport.requests.last.path, '/auth/session');
    });

    test(
      '401 on changePassword maps /auth/session 404 to SessionRevokedFailure',
      () async {
        transport.replies.addAll([
          const net.HttpFailure(401),
          const net.HttpFailure(404),
        ]);
        await expectLater(
          () => repo.changePassword(
            currentPassword: 'old-password',
            newPassword: 'brand-new-strong-password',
          ),
          throwsA(isA<SessionRevokedFailure>()),
        );
        expect(authRepo.renewals, 0);
      },
    );

    test('401 on changePassword maps network failure during probe without blaming password', () async {
      transport.replies.addAll([
        const net.HttpFailure(401),
        const net.TimeoutFailure(),
      ]);
      await expectLater(
        () => repo.changePassword(
          currentPassword: 'old-password',
          newPassword: 'brand-new-strong-password',
        ),
        throwsA(isA<TimedOutFailure>()),
      );
      expect(authRepo.renewals, 0);
    });

    test('404 maps to SessionRevokedFailure', () async {
      transport.replies.add(const net.HttpFailure(404));
      await expectLater(
        () => repo.listSessions(),
        throwsA(isA<SessionRevokedFailure>()),
      );
    });

    test(
      '401 SESSION_REVOKED fails immediately without renewal or session probe',
      () async {
        transport.replies.add(
          const net.HttpFailure(
            401,
            errorCode: net.HttpFailure.sessionRevokedCode,
          ),
        );
        await expectLater(
          () => repo.listSessions(),
          throwsA(isA<SessionRevokedFailure>()),
        );
        expect(authRepo.renewals, 0);
        expect(transport.requests.length, 1);

        transport.replies.add(
          const net.HttpFailure(
            401,
            errorCode: net.HttpFailure.sessionRevokedCode,
          ),
        );
        await expectLater(
          () => repo.changePassword(
            currentPassword: 'old-password-1234',
            newPassword: 'brand-new-strong-password',
          ),
          throwsA(isA<SessionRevokedFailure>()),
        );
        expect(authRepo.renewals, 0);
        expect(transport.requests.length, 2);
        expect(transport.requests.last.path, '/auth/password');
      },
    );
  });
}
