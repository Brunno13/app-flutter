import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter/foundation.dart';

/// Bridges the auth session stream onto Flutter's [Listenable] so routing
/// reacts to sign-in, sign-out and credential expiry.
///
/// Owned by the composition root and disposed with it. Owns the expiry
/// timer: once the session passes [AuthSession.expiresAt] the controller
/// reports anonymous and the router returns to sign-in. Expiration clears the
/// matching repository session as well.
class SessionController extends ChangeNotifier {
  SessionController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _subscription = _repository.watchSession().listen(_onSession);
  }

  final DateTime Function() _now;
  final AuthRepository _repository;
  StreamSubscription<AuthSession?>? _subscription;
  Timer? _expiryTimer;
  AuthSession? _session;

  /// Current local session, or `null` while anonymous.
  AuthSession? get session => _session;

  /// Whether a session inside its validity window is currently held.
  bool get isAuthenticated {
    final session = _session;
    return session != null && session.isActiveAt(_now());
  }

  /// Ends the local session through the repository contract.
  Future<void> signOut() => _repository.logout();

  void _onSession(AuthSession? session) {
    _session = session;
    revalidate();
  }

  /// Recheck on foreground entry even if timers were suspended.
  void revalidate() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    final current = _session;
    if (current != null) {
      final now = _now();
      if (current.isActiveAt(now)) {
        _expiryTimer = Timer(current.expiresAt.difference(now), revalidate);
      } else {
        _session = null;
        if (identical(_repository.currentSession, current)) {
          unawaited(_repository.logout());
          // The logout event will notify the router.
          return;
        }
      }
    }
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
