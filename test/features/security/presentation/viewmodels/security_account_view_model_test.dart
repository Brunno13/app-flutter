import 'dart:async';

import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_biometric_services.dart';

class _FakeSecurityAccountRepository implements SecurityAccountRepository {
  List<ActiveSession> sessions = [];
  Future<List<ActiveSession>> Function()? listHandler;
  SecurityFailure? listError;
  SecurityFailure? revokeError;
  SecurityFailure? revokeOthersError;
  SecurityFailure? changePasswordError;
  int listCalls = 0;
  int changePasswordCalls = 0;
  int revokeOthersCalls = 0;
  final List<String> revokedIds = [];

  @override
  Future<List<ActiveSession>> listSessions() async {
    listCalls++;
    if (listHandler != null) return listHandler!();
    if (listError != null) throw listError!;
    return sessions;
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    if (revokeError != null) throw revokeError!;
    revokedIds.add(sessionId);
    sessions = sessions.where((s) => s.id != sessionId).toList();
  }

  @override
  Future<void> revokeOtherSessions() async {
    revokeOthersCalls++;
    if (revokeOthersError != null) throw revokeOthersError!;
    sessions = sessions.where((s) => s.current).toList();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalls++;
    if (changePasswordError != null) throw changePasswordError!;
    sessions = sessions.where((s) => s.current).toList();
  }
}

ActiveSession _makeSession(String id, {required bool current}) => ActiveSession(
  id: id,
  current: current,
  userAgent: current ? 'iPhone Mobile' : 'okhttp/4.9.2',
  ipAddress: '192.168.1.10',
  createdAt: DateTime.utc(2026, 12, 22),
  lastUsedAt: DateTime.utc(2026, 12, 23),
  expiresAt: DateTime.utc(2027, 1, 22),
);

void main() {
  late FakeBiometricAuthRepository bio;
  late FakeBiometricUnlockPreferences prefs;
  late _FakeSecurityAccountRepository account;
  late int revokedCallbacks;
  late SecurityViewModel model;

  setUp(() {
    bio = FakeBiometricAuthRepository();
    prefs = FakeBiometricUnlockPreferences();
    account = _FakeSecurityAccountRepository();
    revokedCallbacks = 0;
    model = SecurityViewModel(
      prefs,
      bio,
      'user-1',
      accountRepository: account,
      onSessionRevoked: () async => revokedCallbacks++,
    );
  });

  tearDown(() => model.dispose());

  test(
    'loadSessions populates sessions and computes hasOtherSessions',
    () async {
      account.sessions = [
        _makeSession('11111111-1111-4111-8111-111111111111', current: true),
        _makeSession('22222222-2222-4222-8222-222222222222', current: false),
      ];
      await model.loadSessions();
      expect(model.sessions.length, 2);
      expect(model.hasOtherSessions, isTrue);
      expect(model.sessionsFailure, isNull);
    },
  );

  test(
    'changePassword validates policy and reloads sessions on success',
    () async {
      account.sessions = [
        _makeSession('11111111-1111-4111-8111-111111111111', current: true),
        _makeSession('22222222-2222-4222-8222-222222222222', current: false),
      ];
      expect(
        await model.changePassword(
          currentPassword: 'old',
          newPassword: 'short',
        ),
        isFalse,
      );
      expect(model.passwordFailure, isA<InvalidPasswordFailure>());

      final ok = await model.changePassword(
        currentPassword: 'old-password-1234',
        newPassword: 'new-strong-password-1234',
      );
      expect(ok, isTrue);
      expect(model.passwordFailure, isNull);
      expect(model.sessions.length, 1);
      expect(model.sessions.single.current, isTrue);
    },
  );

  test('SessionRevokedFailure invokes onSessionRevoked callback', () async {
    account.listError = const SessionRevokedFailure();
    await model.loadSessions();
    expect(revokedCallbacks, 1);
  });

  test(
    'revokeSession triggers onSessionRevoked only for current session',
    () async {
      final current = _makeSession(
        '11111111-1111-4111-8111-111111111111',
        current: true,
      );
      final other = _makeSession(
        '22222222-2222-4222-8222-222222222222',
        current: false,
      );
      account.sessions = [current, other];
      await model.loadSessions();

      expect(await model.revokeSession(other), isTrue);
      expect(revokedCallbacks, 0);
      expect(model.sessions.length, 1);

      expect(await model.revokeSession(current), isTrue);
      expect(revokedCallbacks, 1);
    },
  );

  test('revokeOtherSessions clears non-current sessions', () async {
    account.sessions = [
      _makeSession('11111111-1111-4111-8111-111111111111', current: true),
      _makeSession('22222222-2222-4222-8222-222222222222', current: false),
    ];
    await model.loadSessions();
    expect(await model.revokeOtherSessions(), isTrue);
    expect(account.revokeOthersCalls, 1);
    expect(model.hasOtherSessions, isFalse);
  });

  test(
    'changePassword handles 401 incorrect password and 404 revoked',
    () async {
      account.changePasswordError = const IncorrectCurrentPasswordFailure();
      expect(
        await model.changePassword(
          currentPassword: 'wrong-password-123',
          newPassword: 'new-strong-password-1234',
        ),
        isFalse,
      );
      expect(model.passwordFailure, isA<IncorrectCurrentPasswordFailure>());

      account.changePasswordError = const SessionRevokedFailure();
      expect(
        await model.changePassword(
          currentPassword: 'old-password-1234',
          newPassword: 'new-strong-password-1234',
        ),
        isFalse,
      );
      expect(revokedCallbacks, 1);
    },
  );

  test(
    'changePassword 429 Retry-After blocks retries until timer expires',
    () async {
      account.changePasswordError = const PasswordRateLimitedFailure(
        retryAfter: Duration(milliseconds: 60),
      );
      expect(
        await model.changePassword(
          currentPassword: 'old-password-1234',
          newPassword: 'new-strong-password-1234',
        ),
        isFalse,
      );
      expect(model.isPasswordRateLimited, isTrue);
      expect(account.changePasswordCalls, 1);

      // Blocked while rate limit timer is active.
      expect(
        await model.changePassword(
          currentPassword: 'old-password-1234',
          newPassword: 'new-strong-password-1234',
        ),
        isFalse,
      );
      expect(account.changePasswordCalls, 1);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(model.isPasswordRateLimited, isFalse);
      account.changePasswordError = null;
      expect(
        await model.changePassword(
          currentPassword: 'old-password-1234',
          newPassword: 'new-strong-password-1234',
        ),
        isTrue,
      );
      expect(account.changePasswordCalls, 2);
    },
  );

  test('forced loadSessions ignores stale in-flight response', () async {
    final first = Completer<List<ActiveSession>>();
    final second = Completer<List<ActiveSession>>();
    var call = 0;
    account.listHandler = () {
      call++;
      return call == 1 ? first.future : second.future;
    };

    final staleFuture = model.loadSessions();
    final freshFuture = model.loadSessions(force: true);

    final onlyCurrent = [
      _makeSession('11111111-1111-4111-8111-111111111111', current: true),
    ];
    final staleWithOther = [
      _makeSession('11111111-1111-4111-8111-111111111111', current: true),
      _makeSession('22222222-2222-4222-8222-222222222222', current: false),
    ];

    second.complete(onlyCurrent);
    await freshFuture;
    expect(model.sessions.length, 1);
    expect(model.isLoadingSessions, isFalse);

    first.complete(staleWithOther);
    await staleFuture;
    expect(model.sessions.length, 1);
    expect(model.sessions.single.current, isTrue);
  });

  test('sessionRevokedHandler overrides DI fallback when set', () async {
    var overrideCalls = 0;
    model.sessionRevokedHandler = () async => overrideCalls++;
    account.listError = const SessionRevokedFailure();
    await model.loadSessions();
    expect(overrideCalls, 1);
    expect(revokedCallbacks, 0);
  });
}
