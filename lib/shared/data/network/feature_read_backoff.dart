/// The Menu and Home endpoints share the server's read quota. Keep the
/// latest Retry-After deadline in memory for the session that received it.
final class FeatureReadBackoff {
  FeatureReadBackoff({Duration Function()? elapsed})
    : _elapsed = elapsed ?? _startClock();

  static Duration Function() _startClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  final Duration Function() _elapsed;
  String? _userId;
  String? _sessionId;
  Duration _deadline = Duration.zero;

  Duration? remaining(String userId, String? sessionId) {
    if (userId != _userId || sessionId != _sessionId) return null;
    final remaining = _deadline - _elapsed();
    return remaining > Duration.zero ? remaining : null;
  }

  void defer(String userId, String? sessionId, Duration? delay) {
    if (delay == null || delay <= Duration.zero) return;
    final previous = remaining(userId, sessionId);
    if (previous != null && previous >= delay) return;
    _userId = userId;
    _sessionId = sessionId;
    _deadline = _elapsed() + delay;
  }

  void reset() {
    _userId = null;
    _sessionId = null;
    _deadline = Duration.zero;
  }
}
