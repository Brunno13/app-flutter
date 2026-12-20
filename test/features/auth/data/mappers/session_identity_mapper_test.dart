import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/mappers/session_identity_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

const validBody = '''
{
  "user": {
    "id": "11111111-1111-4111-8111-111111111111",
    "name": "Pessoa de teste",
    "email": "pessoa@example.invalid",
    "roles": ["USER"]
  },
  "sessionId": "22222222-2222-4222-8222-222222222222",
  "expiresAt": "2027-01-19T12:00:00.123Z"
}
''';

String mutatedBody(void Function(Map<String, dynamic>) mutate) {
  final map = jsonDecode(validBody) as Map<String, dynamic>;
  mutate(map);
  return jsonEncode(map);
}

void expectUnexpected(String body, {String? reason}) {
  expect(
    () => SessionIdentityMapper.toIdentity(body),
    throwsA(isA<UnexpectedResponseFailure>()),
    reason: reason,
  );
}

void main() {
  test('maps the published identity payload', () {
    final identity = SessionIdentityMapper.toIdentity(validBody);
    expect(identity.user.id, '11111111-1111-4111-8111-111111111111');
    expect(identity.user.name, 'Pessoa de teste');
    expect(identity.user.roles, ['USER']);
    expect(identity.sessionId, '22222222-2222-4222-8222-222222222222');
    expect(identity.expiresAt, DateTime.utc(2027, 1, 19, 12, 0, 0, 123));
    expect(identity.expiresAt.millisecond, 123);
    // The session identifier stays distinct from the user identifier.
    expect(identity.sessionId, isNot(identity.user.id));
  });

  test('rejects malformed JSON and non-object payloads', () {
    expectUnexpected('{');
    expectUnexpected('[]');
    expectUnexpected('');
  });

  test('rejects deviations in the user payload', () {
    expectUnexpected(mutatedBody((map) => map.remove('user')));
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>).remove('id')),
    );
    expectUnexpected(
      mutatedBody((map) => (map['user'] as Map<String, dynamic>)['id'] = '7'),
    );
  });

  test('rejects deviations in the session identifier', () {
    for (final value in ['', '7', '   ', 42]) {
      expectUnexpected(
        mutatedBody((map) => map['sessionId'] = value),
        reason: '$value',
      );
    }
    expectUnexpected(mutatedBody((map) => map.remove('sessionId')));
  });

  test('rejects deviations in the absolute deadline', () {
    for (final value in [
      '2027-01-19T12:00:00', // no zone designator
      '2027-13-19T12:00:00Z', // month rollover
      'not-a-date',
    ]) {
      expectUnexpected(
        mutatedBody((map) => map['expiresAt'] = value),
        reason: value,
      );
    }
    expectUnexpected(mutatedBody((map) => map.remove('expiresAt')));
    expectUnexpected(mutatedBody((map) => map['expiresAt'] = 12345));
  });
}
