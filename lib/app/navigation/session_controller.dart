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
  bool _disposed = false;

  /// Current local session, or `null` while anonymous.
  AuthSession? get session => _session;

  bool get isRenewing => _pending != null;

  /// Whether a usable local session is currently held: either the access
  /// credential is inside its validity window, or the session is still
  /// renewable (including while offline awaiting connectivity to rotate).
  bool get isAuthenticated {
    final session = _session;
    if (session == null) return false;
    final now = _now();
    return session.isActiveAt(now) || session.isRenewableAt(now);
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
    if (_disposed) return;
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
        // Confirm an offline-hydrated session in the background once
        // connectivity returns; a no-op when already remotely confirmed.
        if (identical(_repository.currentSession, current)) {
          unawaited(_repository.restore());
        }
      } else if (identical(_repository.currentSession, current)) {
        // Access expired: ask for one renewal. On success or rejection the
        // stream publishes the replacement or clears the session; on a
        // pre-transmission offline failure the session stays local until the
        // next resume or user action, without retrying in a loop.
        if (!identical(_pending, current)) {
          _startRenewal(current);
          return;
        }
        return;
      }
    }
    notifyListeners();
  }

  void _startRenewal(AuthSession current) {
    _pending = current;
    notifyListeners();
    unawaited(
      _repository.renew().whenComplete(() {
        if (_disposed || !identical(_pending, current)) return;
        _pending = null;
        if (!identical(_session, current)) {
          notifyListeners();
          return;
        }
        final now = _now();
        if (current.isRenewableAt(now)) {
          final deadline =
              current.refreshExpiresAt.isBefore(current.sessionExpiresAt)
              ? current.refreshExpiresAt
              : current.sessionExpiresAt;
          _expiryTimer?.cancel();
          _expiryTimer = Timer(deadline.difference(now), revalidate);
        }
        notifyListeners();
      }),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _subscription?.cancel();
    _subscription = null;
    super.dispose();
  }
}
