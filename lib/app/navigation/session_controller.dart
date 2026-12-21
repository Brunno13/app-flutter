import 'dart:async';

import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter/foundation.dart';

/// Bridges the auth session stream onto Flutter's [Listenable] so routing
/// reacts to sign-in, sign-out and credential expiry.
///
/// Owned by the composition root and disposed with it. Owns the expiry
/// timer: once the session passes [AuthSession.expiresAt] the access is
/// over, and the controller asks the repository for one renewal while the
/// session is still renewable — the repository publishes the replacement
/// or clears the state, and the stream event notifies the router. Only a
/// session that can no longer be renewed returns to sign-in. Expiration
/// never calls the logout endpoint: revocation is reserved for an explicit
/// sign-out.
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
  AuthSession? _pending;

  /// Current local session, or `null` while anonymous.
  AuthSession? get session => _session;

  bool get isRenewing => _pending != null;

  /// Whether a session that is usable right now is currently held: the
  /// access is inside its validity window, or the session is still
  /// renewable and a renewal is pending.
  bool get isAuthenticated {
    final session = _session;
    if (session == null) return false;
    final now = _now();
    return session.isActiveAt(now) ||
        (identical(_pending, session) && session.isRenewableAt(now));
  }

  /// Ends the session through the repository contract and reports whether
  /// the server confirmed the revocation.
  Future<LogoutOutcome> signOut() {
    // Drop the local snapshot before another tap or a slow network reply.
    final result = _repository.logout();
    _onSession(null);
    return result;
  }

  void _onSession(AuthSession? session) {
    _pending = null;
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
        final limit = current.expiresAt.isBefore(current.sessionExpiresAt)
            ? current.expiresAt
            : current.sessionExpiresAt;
        _expiryTimer = Timer(limit.difference(now), revalidate);
      } else if (identical(_repository.currentSession, current)) {
        // Access expired: ask for one renewal. The repository publishes
        // the replacement or clears the session; the stream event will
        // notify the router.
        if (!identical(_pending, current)) {
          _pending = current;
          unawaited(_repository.renew());
          notifyListeners();
        }
        return;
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
