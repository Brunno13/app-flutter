/// Confirmed reachability state of the configured backend API.
enum ReachabilityState { unknown, online, offline }

/// Pure Dart port tracking whether the configured API is reachable.
///
/// Implementations run strictly in foreground (no background services) and
/// combine OS network interface transitions, `resumed` events, passive
/// transport signals and lightweight `GET /status` probes with debounce/TTL.
abstract interface class ApiReachability {
  ReachabilityState get state;

  /// True only when the API has been confirmed unreachable.
  bool get isOffline;

  /// Emits the current state immediately and every subsequent change.
  Stream<ReachabilityState> watchState();

  /// Emits whenever a probe confirms the API is online, including after a
  /// network handoff (e.g. `5G -> Wi-Fi` or `5G -> VPN`).
  Stream<bool> get onProbeSucceeded;

  /// Checks API reachability now. Reuses a recent positive result when
  /// [force] is `false` and the configured TTL has not elapsed.
  Future<bool> check({bool force = false});

  /// Updates foreground mode. Returning to foreground cancels idle pauses
  /// and triggers a lightweight check when needed.
  void setForeground(bool isForeground);

  /// Tells the monitor whether pending sync work exists so the optional
  /// foreground idle probe stays disabled while online and idle.
  void setPendingWork(bool hasPending);

  /// Passive signal emitted when an API request receives a valid HTTP reply.
  void reportReachable();

  /// Passive signal emitted when an API request fails before receiving a
  /// response (offline, DNS failure, refused socket or connect timeout).
  void reportUnreachable();

  void dispose();
}
