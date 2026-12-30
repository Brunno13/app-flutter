import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';

/// In-memory [AuthRepository] that drives presentation tests
/// deterministically, without transport or server.
class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthSession?>.broadcast();

  /// Credentials passed to [login], in call order.
  final logins = <({String email, String password})>[];

  /// Number of [logout] calls.
  int logouts = 0;

  /// Number of [renew] calls.
  int renewals = 0;

  /// Number of [restore] calls.
  int restores = 0;

  /// Failure thrown by the next [login] call; cleared after use.
  AuthFailure? nextFailure;

  /// While non-null, [login] stays in flight until it is completed.
  Completer<void>? loginGate;

  /// Outcome returned by [logout]; defaults to a confirmed revocation.
  Completer<void>? logoutGate;
  LogoutOutcome logoutOutcome = LogoutOutcome.revoked;

  /// Outcome returned by [restore]; defaults to no usable record.
  RestoreOutcome restoreOutcome = RestoreOutcome.needsLogin;

  /// Session [renew] publishes; the default (null) clears the session,
  /// mirroring a renewal that is unavailable or lost.
  AuthSession? renewalSession;

  /// While non-null, [renew] stays in flight until it is completed.
  Completer<void>? renewGate;

  /// Pushes [session] as the new session state to current watchers.
  void emit(AuthSession? session) {
    currentSession = session;
    _controller.add(session);
  }

  @override
  AuthSession? currentSession;

  @override
  Stream<AuthSession?> watchSession() => _controller.stream;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    logins.add((email: email, password: password));
    final gate = loginGate;
    if (gate != null) await gate.future;
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      throw failure;
    }
    final session = AuthSession(
      user: AuthUser(
        id: 'user-fixture',
        name: 'Test User',
        email: email,
        roles: const ['USER'],
      ),
      issuedAt: DateTime.now().toUtc(),
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      refreshExpiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      sessionExpiresAt: DateTime.now().toUtc().add(const Duration(days: 30)),
    );
    emit(session);
    return session;
  }

  /// Outcome returned by [restoreLocal]; defaults to [restoreOutcome].
  RestoreOutcome? restoreLocalOutcome;

  @override
  Future<RestoreOutcome> restoreLocal() async {
    return restoreLocalOutcome ?? restoreOutcome;
  }

  @override
  Future<RestoreOutcome> restore() async {
    restores++;
    return restoreOutcome;
  }

  @override
  Future<RenewalOutcome> renew() async {
    renewals++;
    final gate = renewGate;
    if (gate != null) await gate.future;
    final session = renewalSession;
    emit(session);
    return session == null ? RenewalOutcome.ended : RenewalOutcome.renewed;
  }

  @override
  Future<LogoutOutcome> logout() async {
    logouts++;
    emit(null);
    if (logoutGate != null) await logoutGate!.future;
    return logoutOutcome;
  }
}
