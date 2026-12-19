import 'dart:async';

/// One cancellation scope for sequential or concurrent requests.
///
/// Reuse this token while the scope is active. Cancellation is permanent:
/// pending requests are notified and subsequent requests must fail immediately.
class CancellationToken {
  final _events = StreamController<void>.broadcast();

  /// Whether [cancel] has already been called.
  bool get isCancelled => _events.isClosed;

  /// Whether any consumer is still listening for cancellation.
  bool get hasListeners => _events.hasListener;

  /// Subscribe for the lifetime of an operation. Cancel the subscription when
  /// the operation finishes, even if the scope remains active.
  StreamSubscription<void> onCancel(void Function() callback) {
    final events = isCancelled ? Stream<void>.value(null) : _events.stream;
    return events.listen((_) => callback());
  }

  /// For consumers that wait for the entire lifetime of the scope.
  /// Shorter operations should use [onCancel] to detach when they finish.
  Future<void> get whenCancelled =>
      isCancelled ? Future<void>.value() : _events.stream.first;

  /// Cancels the scope once. Later calls have no effect.
  void cancel() {
    if (isCancelled) return;
    _events.add(null);
    unawaited(_events.close());
  }
}
