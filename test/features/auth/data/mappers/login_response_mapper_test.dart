import 'dart:convert';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/mappers/login_response_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

const validBody = '''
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

String mutatedBody(void Function(Map<String, dynamic>) mutate) {
  final map = jsonDecode(validBody) as Map<String, dynamic>;
  mutate(map);
  return jsonEncode(map);
}

final requestedAt = DateTime.utc(2026, 12, 19);

AuthSession parse(String body) =>
    LoginResponseMapper.toSession(body, requestedAt: requestedAt);

void expectUnexpected(String body) {
  expect(() => parse(body), throwsA(isA<UnexpectedResponseFailure>()));
}

void main() {
  test('maps the published payload onto the session', () {
    final session = parse(validBody);
    expect(session.toString(), isNot(contains('opaque-fixture-access-token')));
    expect(session.user.id, 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55');
    expect(session.user.name, 'Test User');
    expect(session.user.email, 'tester@example.org');
    expect(session.user.roles, ['USER']);
    expect(session.issuedAt.isUtc, isTrue);
    expect(session.expiresAt.isUtc, isTrue);
    expect(session.issuedAt, requestedAt);
    // expiresIn counts seconds from issuance.
    expect(
      session.expiresAt.difference(session.issuedAt),
      const Duration(seconds: 900),
    );
    expect(session.isActiveAt(requestedAt), isTrue);
  });

  test('accepts the boundary expiresIn values', () {
    for (final seconds in [1, 3600]) {
      final result = parse(mutatedBody((map) => map['expiresIn'] = seconds));
      expect(
        result.expiresAt.difference(result.issuedAt),
        Duration(seconds: seconds),
      );
    }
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

  test('rejects non-UUID strings and whitespace credentials', () {
    for (final id in ['7', ' ', 'f2b4538e-fdb5-4a53-95b0-aa19e064ad5Z']) {
      expectUnexpected(mutatedBody((map) => map['user']['id'] = id));
    }
    expectUnexpected(mutatedBody((map) => map['accessToken'] = '   '));
  });

  test('rejects deviations in the token fields', () {
    expectUnexpected(mutatedBody((map) => map.remove('accessToken')));
    expectUnexpected(mutatedBody((map) => map['accessToken'] = ''));
    expectUnexpected(mutatedBody((map) => map['accessToken'] = 42));
    expectUnexpected(mutatedBody((map) => map.remove('tokenType')));
    expectUnexpected(mutatedBody((map) => map['tokenType'] = 'bearer'));
    expectUnexpected(mutatedBody((map) => map['tokenType'] = 'Basic'));
  });

  test('rejects deviations in expiresIn', () {
    expectUnexpected(mutatedBody((map) => map.remove('expiresIn')));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 0));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = -1));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 3601));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = 900.5));
    expectUnexpected(mutatedBody((map) => map['expiresIn'] = '900'));
  });

  test('rejects deviations in the user payload', () {
    expectUnexpected(mutatedBody((map) => map.remove('user')));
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
