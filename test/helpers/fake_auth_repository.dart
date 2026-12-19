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

  /// Failure thrown by the next [login] call; cleared after use.
  AuthFailure? nextFailure;

  /// While non-null, [login] stays in flight until it is completed.
  Completer<void>? loginGate;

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
    );
    emit(session);
    return session;
  }

  @override
  Future<void> logout() async {
    logouts++;
    emit(null);
  }
}
