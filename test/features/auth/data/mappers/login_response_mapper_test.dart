import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/mappers/login_response_mapper.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record.dart';
import 'package:flutter_test/flutter_test.dart';

const validBody = '''
{
  "accessToken": "opaque-fixture-access-token",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "refreshToken": "fixture-refresh-token-0123456789abcdef",
  "refreshTokenExpiresAt": "2026-12-27T12:00:00.123Z",
  "sessionExpiresAt": "2027-01-19T12:00:00.123Z",
  "user": {
    "id": "f2b4538e-fdb5-4a53-95b0-aa19e064ad55",
    "name": "Test User",
    "email": "tester@example.org",
    "roles": ["USER"]
  }
}
''';

String mutatedBody(void Function(Map<String, dynamic>) mutate) {
  final map = jsonDecode(validBody) as Map<String, dynamic>;
  mutate(map);
  return jsonEncode(map);
}

final requestedAt = DateTime.utc(2026, 12, 20, 12);

AuthSessionRecord parse(String body) =>
    LoginResponseMapper.toRecord(body, requestedAt: requestedAt);

void expectUnexpected(String body, {String? reason}) {
  expect(
    () => parse(body),
    throwsA(isA<UnexpectedResponseFailure>()),
    reason: reason,
  );
}

void main() {
  test('maps the full seven-field payload onto the record', () {
    final record = parse(validBody);
    // Secrets never appear in any representation.
    expect(record.toString(), isNot(contains('opaque-fixture-access-token')));
    expect(record.toString(), isNot(contains('fixture-refresh-token')));
    expect(
      record.toSession().toString(),
      isNot(contains('opaque-fixture-access-token')),
    );
    expect(record.accessToken, 'opaque-fixture-access-token');
    expect(record.refreshToken, 'fixture-refresh-token-0123456789abcdef');
    expect(record.sessionId, isNull);
    expect(record.user.id, 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55');
    expect(record.user.name, 'Test User');
    expect(record.user.email, 'tester@example.org');
    expect(record.user.roles, ['USER']);
    expect(record.accessIssuedAt.isUtc, isTrue);
    expect(record.accessExpiresAt.isUtc, isTrue);
    expect(record.refreshExpiresAt.isUtc, isTrue);
    expect(record.sessionExpiresAt.isUtc, isTrue);
    expect(record.accessIssuedAt, requestedAt);
    // expiresIn counts seconds from the request start (conservative bound).
    expect(
      record.accessExpiresAt.difference(record.accessIssuedAt),
      const Duration(seconds: 900),
    );
    // The server deadlines are kept exactly, never recomputed locally.
    expect(record.refreshExpiresAt, DateTime.utc(2026, 12, 27, 12, 0, 0, 123));
    expect(record.sessionExpiresAt, DateTime.utc(2027, 1, 19, 12, 0, 0, 123));
    // Millisecond precision survives the mapping.
    expect(record.refreshExpiresAt.millisecond, 123);
    expect(record.accessActiveAt(requestedAt), isTrue);
    expect(record.isRenewableAt(requestedAt), isTrue);
  });

  test('keeps the three deadlines distinct on the published session', () {
    final session = parse(validBody).toSession();
    // Access, idle and absolute bounds never share a value here.
    expect(session.expiresAt, isNot(session.refreshExpiresAt));
    expect(session.refreshExpiresAt, isNot(session.sessionExpiresAt));
    expect(session.expiresAt, isNot(session.sessionExpiresAt));
    expect(session.isActiveAt(requestedAt), isTrue);
    expect(session.isRenewableAt(requestedAt), isTrue);
  });

  test('accepts the boundary expiresIn values', () {
    for (final seconds in [1, 3600]) {
      final result = parse(mutatedBody((map) => map['expiresIn'] = seconds));
      expect(
        result.accessExpiresAt.difference(result.accessIssuedAt),
        Duration(seconds: seconds),
      );
    }
  });

  test('accepts the boundary refresh token lengths', () {
    for (final length in [
      LoginResponseMapper.minRefreshTokenLength,
      LoginResponseMapper.maxRefreshTokenLength,
    ]) {
      final result = parse(
        mutatedBody((map) => map['refreshToken'] = 'r' * length),
      );
      expect(result.refreshToken.length, length);
    }
  });

  test('rejects refresh tokens outside the published bounds', () {
    // 31 and 129 characters, and a whitespace-only value of valid length.
    expectUnexpected(mutatedBody((map) => map['refreshToken'] = 'r' * 31));
    expectUnexpected(mutatedBody((map) => map['refreshToken'] = 'r' * 129));
    expectUnexpected(mutatedBody((map) => map['refreshToken'] = ' ' * 32));
    expectUnexpected(mutatedBody((map) => map.remove('refreshToken')));
    expectUnexpected(mutatedBody((map) => map['refreshToken'] = 42));
  });

  test('rejects invalid renewal and session deadlines', () {
    for (final value in [
      '2026-12-27T12:00:00', // no zone designator: local, never UTC
      '2026-12-27 12:00:00Z', // not ISO-8601
      '2026-13-01T12:00:00Z', // month rollover
      '2026-02-30T12:00:00Z', // day rollover
      '2026-12-27T24:00:00Z', // hour out of range
      '2026-12-27T12:00:60Z', // second out of range
      'not-a-date',
    ]) {
      expectUnexpected(
        mutatedBody((map) => map['refreshTokenExpiresAt'] = value),
        reason: value,
      );
      expectUnexpected(
        mutatedBody((map) => map['sessionExpiresAt'] = value),
        reason: value,
      );
    }
    expectUnexpected(mutatedBody((map) => map.remove('refreshTokenExpiresAt')));
    expectUnexpected(mutatedBody((map) => map.remove('sessionExpiresAt')));
    expectUnexpected(
      mutatedBody((map) => map['refreshTokenExpiresAt'] = 12345),
    );
    // The renewal deadline can never outlive the absolute session.
    expectUnexpected(
      mutatedBody((map) {
        map['refreshTokenExpiresAt'] = '2027-01-20T12:00:00Z';
        map['sessionExpiresAt'] = '2027-01-19T12:00:00Z';
      }),
    );
  });

  test('rejects duplicate roles', () {
    expectUnexpected(
      mutatedBody((map) => map['user']['roles'] = ['USER', 'USER']),
    );
  });

  test('accepts an empty roles list', () {
    final result = parse(
      mutatedBody((map) {
        final user = map['user'] as Map<String, dynamic>;
        user['roles'] = <String>[];
      }),
    );
    expect(result.user.roles, isEmpty);
  });

  test('rejects malformed JSON and non-object payloads', () {
    expectUnexpected('{');
    expectUnexpected('[]');
    expectUnexpected('"text"');
    expectUnexpected('');
  });

  test('rejects partial responses: every field is required', () {
    // A login response missing any of the seven fields is not a renewable
    // session and must never be accepted.
    for (final field in [
      'accessToken',
      'tokenType',
      'expiresIn',
      'refreshToken',
      'refreshTokenExpiresAt',
      'sessionExpiresAt',
      'user',
    ]) {
      expectUnexpected(mutatedBody((map) => map.remove(field)), reason: field);
    }
  });

  test('rejects non-UUID strings and whitespace credentials', () {
    for (final id in ['7', ' ', 'f2b4538e-fdb5-4a53-95b0-aa19e064ad5Z']) {
      expectUnexpected(mutatedBody((map) => map['user']['id'] = id));
    }
    expectUnexpected(mutatedBody((map) => map['accessToken'] = '   '));
  });

  test('rejects deviations in the token fields', () {
    expectUnexpected(mutatedBody((map) => map['accessToken'] = ''));
    expectUnexpected(mutatedBody((map) => map['accessToken'] = 42));
    expectUnexpected(mutatedBody((map) => map['tokenType'] = 'bearer'));
    expectUnexpected(mutatedBody((map) => map['tokenType'] = 'Basic'));
  });

  test('rejects deviations in expiresIn', () {
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 0));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = -1));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 3601));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 900.5));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = '900'));
  });

  test('rejects deviations in the user payload', () {
    expectUnexpected(mutatedBody((map) => map['user'] = 'Test User'));
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>).remove('id')),
    );
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>)['id'] = ''),
    );
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>)['id'] = 7),
    );
    expectUnexpected(
      mutatedBody(
        (map) => (map['user'] as Map<String, dynamic>).remove('name'),
      ),
    );
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>)['email'] = ''),
    );
    expectUnexpected(
      mutatedBody(
        (map) => (map['user'] as Map<String, dynamic>).remove('email'),
      ),
    );
    expectUnexpected(
      mutatedBody(
        (map) => (map['user'] as Map<String, dynamic>).remove('roles'),
      ),
    );
    expectUnexpected(
      mutatedBody(
        (map) => (map['user'] as Map<String, dynamic>)['roles'] = 'USER',
      ),
    );
    expectUnexpected(
      mutatedBody(
        (map) => (map['user'] as Map<String, dynamic>)['roles'] = ['USER', 42],
      ),
    );
  });
}
