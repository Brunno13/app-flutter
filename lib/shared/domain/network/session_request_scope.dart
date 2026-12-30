import 'dart:async';

import 'cancellation_token.dart';
import 'network_failure.dart';
import 'session_generation.dart';

/// Binds a group of requests to one logical session. A session owner can
/// invalidate queued sends independently of credentials rotated in that session.
final class SessionRequestScope {
  SessionRequestScope({
    required this.session,
    required this.cancellationToken,
    required this._canSend,
  });

  static final _zoneKey = Object();

  static SessionRequestScope? get current =>
      Zone.current[_zoneKey] as SessionRequestScope?;

  final SessionGeneration session;
  final CancellationToken cancellationToken;
  final bool Function() _canSend;

  void checkCurrent() {
    if (cancellationToken.isCancelled || !_canSend()) {
      throw const CancelledFailure();
    }
  }

  T run<T>(T Function() action) {
    checkCurrent();
    return runZoned(action, zoneValues: {_zoneKey: this});
  }
}
