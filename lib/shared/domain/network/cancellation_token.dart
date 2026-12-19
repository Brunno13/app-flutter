import 'dart:async';

/// Cooperative cancellation for outbound requests, independent of any HTTP
/// client. Data adapters bridge the token to their client's cancellation
/// mechanism.
class CancellationToken {
  bool _cancelled = false;
  Completer<void>? _completer;

  /// Whether [cancel] has already been called.
  bool get isCancelled => _cancelled;

  /// Completes when the token is cancelled; completes immediately when the
  /// token is already cancelled.
  Future<void> get whenCancelled {
    if (_cancelled) return Future<void>.value();
    return (_completer ??= Completer<void>()).future;
  }

  /// Cancels the token. Later calls have no effect.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _completer?.complete();
  }
}
