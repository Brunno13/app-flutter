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
    test('normalizes every timestamp to UTC', () {
      final session = AuthSession(
        user: _user(),
        issuedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
        sessionExpiresAt: DateTime.now().add(const Duration(days: 30)),
      );
      expect(session.issuedAt.isUtc, isTrue);
      expect(session.expiresAt.isUtc, isTrue);
      expect(session.refreshExpiresAt.isUtc, isTrue);
      expect(session.sessionExpiresAt.isUtc, isTrue);
    });

    test('isActiveAt is strictly inside the access validity window', () {
      final issued = DateTime.utc(2026, 12, 19, 12);
      final session = AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(seconds: 900)),
        refreshExpiresAt: issued.add(const Duration(days: 7)),
        sessionExpiresAt: issued.add(const Duration(days: 30)),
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

    test('keeps the three deadlines independent', () {
      // Access expired while both server deadlines are open: the access is
      // over but the session is still renewable — the three checks answer
      // different questions and never borrow each other's bound.
      final issued = DateTime.utc(2026, 12, 19, 12);
      final session = AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(seconds: 900)),
        refreshExpiresAt: issued.add(const Duration(days: 7)),
        sessionExpiresAt: issued.add(const Duration(days: 30)),
      );
      final afterAccess = issued.add(const Duration(hours: 1));
      expect(session.isActiveAt(afterAccess), isFalse);
      expect(session.isRenewableAt(afterAccess), isTrue);

      // Past the renewal deadline but inside the absolute session: no
      // renewal, the session still exists as state.
      final afterIdle = issued.add(const Duration(days: 8));
      expect(session.isRenewableAt(afterIdle), isFalse);
      expect(session.sessionExpiresAt.isAfter(afterIdle), isTrue);

      // Past the absolute deadline: nothing is renewable anymore.
      final afterAbsolute = issued.add(const Duration(days: 31));
      expect(session.isRenewableAt(afterAbsolute), isFalse);
    });

    test('isRenewableAt is strictly before both server deadlines', () {
      final issued = DateTime.utc(2026, 12, 19, 12);
      final refresh = issued.add(const Duration(days: 7));
      final absolute = issued.add(const Duration(days: 30));
      final session = AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(seconds: 900)),
        refreshExpiresAt: refresh,
        sessionExpiresAt: absolute,
      );
      expect(
        session.isRenewableAt(refresh.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(session.isRenewableAt(refresh), isFalse);
      // The earlier of the two deadlines rules the renewal.
      expect(
        session.isRenewableAt(absolute.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(session.isRenewableAt(absolute), isFalse);
    });

    test('compares by value including the session identifier', () {
      final issued = DateTime.utc(2026, 12, 19, 12);
      AuthSession build({String? sessionId}) => AuthSession(
        user: _user(),
        issuedAt: issued,
        expiresAt: issued.add(const Duration(minutes: 15)),
        refreshExpiresAt: issued.add(const Duration(days: 7)),
        sessionExpiresAt: issued.add(const Duration(days: 30)),
        sessionId: sessionId,
      );
      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(), isNot(build(sessionId: 'session-fixture')));
      expect(
        build(sessionId: 'session-fixture'),
        isNot(build(sessionId: 'other-fixture')),
      );
    });

    test('toString redacts the session identifier', () {
      final session = AuthSession(
        user: _user(),
        issuedAt: DateTime.utc(2026, 12, 19, 12),
        expiresAt: DateTime.utc(2026, 12, 19, 12, 15),
        refreshExpiresAt: DateTime.utc(2026, 12, 26, 12),
        sessionExpiresAt: DateTime.utc(2027, 1, 18, 12),
        sessionId: '22222222-2222-4222-8222-222222222222',
      );
      expect(
        session.toString(),
        isNot(contains('22222222-2222-4222-8222-222222222222')),
      );
    });
  });
}
