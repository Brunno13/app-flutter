import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter_test/flutter_test.dart';

AuthUser _user({List<String> roles = const ['USER']}) => AuthUser(
  id: 'f2b4538e-fdb5-4a53-95b0-aa19e064ad55',
  name: 'Test User',
  email: 'tester@example.org',
  roles: roles,
);

void main() {
  group('AuthUser', () {
    test('keeps the constructor roles list immutable', () {
      final roles = ['USER', 'ADMIN'];
      final user = AuthUser(
        id: 'id',
        name: 'Name',
        email: 'user@example.org',
        roles: roles,
      );
      roles.add('EXTRA');
      expect(user.roles, ['USER', 'ADMIN']);
    });

    test('compares by value including the roles order', () {
      expect(_user(), _user());
      expect(_user().hashCode, _user().hashCode);
      expect(_user(roles: ['USER', 'ADMIN']), _user(roles: ['USER', 'ADMIN']));
      expect(
        _user(roles: ['USER', 'ADMIN']),
        isNot(_user(roles: ['ADMIN', 'USER'])),
      );
      expect(_user(), isNot(_user(roles: ['USER', 'USER'])));
    });

    test('toString redacts personal data', () {
      final text = _user().toString();
      expect(text, isNot(contains(_user().id)));
      expect(text, isNot(contains(_user().email)));
    });
  });

  group('AuthSession', () {
    test('normalizes both timestamps to UTC', () {
      final session = AuthSession(
        user: _user(),
        issuedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(session.issuedAt.isUtc, isTrue);
      expect(session.expiresAt.isUtc, isTrue);
    });

    test('isActiveAt is strictly inside the validity window', () {
      final issued = DateTime.utc(2026, 12, 19, 12);
      final session = AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(seconds: 900)),
      );
      expect(
        session.isActiveAt(issued.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(session.isActiveAt(issued), isTrue);
      expect(
        session.isActiveAt(issued.add(const Duration(seconds: 899))),
        isTrue,
      );
      expect(
        session.isActiveAt(issued.add(const Duration(seconds: 900))),
        isFalse,
      );
      expect(
        session.isActiveAt(issued.add(const Duration(seconds: 901))),
        isFalse,
      );
      // A local representation of the same instant stays consistent.
      expect(session.isActiveAt(issued.toLocal()), isTrue);
    });

    test('compares by value', () {
      final issued = DateTime.utc(2026, 12, 19, 12);
      AuthSession build() => AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(minutes: 15)),
      );
      expect(build(), build());
      expect(build().hashCode, build().hashCode);
    });
  });
}
