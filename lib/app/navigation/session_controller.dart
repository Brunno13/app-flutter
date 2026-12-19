import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter/foundation.dart';

/// Bridges the auth session stream onto Flutter's [Listenable] so routing
/// reacts to sign-in, sign-out and credential expiry.
///
/// Owned by the composition root and disposed with it. Owns the expiry
/// timer: once the session passes [AuthSession.expiresAt] the controller
/// reports anonymous and the router returns to sign-in. The repository
/// keeps its own session until the next login or logout.
class SessionController extends ChangeNotifier {
  SessionController(this._repository) {
    _subscription = _repository.watchSession().listen(_onSession);
  }

  final AuthRepository _repository;
  StreamSubscription<AuthSession?>? _subscription;
  Timer? _expiryTimer;
  AuthSession? _session;

  /// Current local session, or `null` while anonymous.
  AuthSession? get session => _session;

  /// Whether a session inside its validity window is currently held.
  bool get isAuthenticated {
    final session = _session;
    return session != null && session.isActiveAt(DateTime.now());
  }

  /// Ends the local session through the repository contract.
  Future<void> signOut() => _repository.logout();

  void _onSession(AuthSession? session) {
    _session = session;
    _restartExpiryTimer(session);
    notifyListeners();
  }

  void _restartExpiryTimer(AuthSession? session) {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    if (session == null) return;
    final remaining = session.expiresAt.difference(DateTime.now());
    if (remaining > Duration.zero) {
      _expiryTimer = Timer(remaining, _onExpired);
    }
  }

  void _onExpired() {
    _expiryTimer = null;
    // The session object stays until the next login or logout; the
    // controller now reports anonymous and routing re-evaluates.
    notifyListeners();
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _subscription?.cancel();
    _subscription = null;
    super.dispose();
  }
}
