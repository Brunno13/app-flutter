import 'dart:async';

import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:app_flutter/shared/domain/network/network_connectivity.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:app_flutter/shared/domain/streams/watch_with_initial.dart';

/// Foreground-only API reachability monitor backed by `GET /status` probes
/// and optional [NetworkConnectivity] events.
///
/// Designed for private deployments (e.g. LAN/VPN vs 5G without VPN): OS
/// connectivity changes trigger a debounced `GET /status` probe only while
/// the app is in foreground, and an optional idle interval polls only when
/// offline or when pending sync work exists. No background services run.
class HttpServerReachability implements ApiReachability {
  HttpServerReachability({
    required this._probe,
    this._connectivity,
    this.ttl = const Duration(seconds: 30),
    this.debounce = const Duration(milliseconds: 500),
    this.idleCheckInterval = const Duration(seconds: 60),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _startListening();
  }

  /// Creates a monitor probing the public `GET /status` endpoint of [transport].
  factory HttpServerReachability.forTransport(
    HttpTransport transport, {
    NetworkConnectivity? connectivity,
    Duration probeTimeout = const Duration(seconds: 5),
    Duration ttl = const Duration(seconds: 30),
    Duration debounce = const Duration(milliseconds: 500),
    Duration? idleCheckInterval = const Duration(seconds: 60),
    DateTime Function()? now,
  }) {
    return HttpServerReachability(
      probe: () async {
        try {
          final response = await transport.send(
            HttpRequest(
              method: HttpMethod.get,
              path: statusPath,
              timeout: probeTimeout,
              bypassPendingSync: true,
            ),
          );
          return response.statusCode == 200;
        } on Object {
          return false;
        }
      },
      connectivity: connectivity,
      ttl: ttl,
      debounce: debounce,
      idleCheckInterval: idleCheckInterval,
      now: now,
    );
  }

  static const String statusPath = '/status';

  final Future<bool> Function() _probe;
  final NetworkConnectivity? _connectivity;
  final Duration ttl;
  final Duration debounce;
  final Duration? idleCheckInterval;
  final DateTime Function() _now;

  final StreamController<ReachabilityState> _stateChanges =
      StreamController<ReachabilityState>.broadcast();
  final StreamController<bool> _probeSuccesses =
      StreamController<bool>.broadcast();

  StreamSubscription<Set<NetworkInterfaceType>>? _connectivitySub;
  Timer? _debounceTimer;
  Timer? _idleTimer;
  Future<bool>? _inFlight;
  int _networkRevision = 0;
  int? _probeRevision;

  ReachabilityState _state = ReachabilityState.unknown;
  Set<NetworkInterfaceType>? _lastInterfaces;
  DateTime? _lastCheckedAt;
  bool _isForeground = true;
  bool _hasPendingWork = false;
  bool _pendingCheckOnResume = false;
  bool _disposed = false;

  @override
  ReachabilityState get state => _state;

  @override
  bool get isOffline => _state == ReachabilityState.offline;

  @override
  Stream<ReachabilityState> watchState() =>
      watchWithInitial(_stateChanges.stream, () => _state);

  @override
  Stream<bool> get onProbeSucceeded => _probeSuccesses.stream;

  void _startListening() {
    final connectivity = _connectivity;
    if (connectivity == null) return;
    unawaited(
      connectivity.currentInterfaces().then((interfaces) {
        if (_disposed) return;
        _lastInterfaces ??= interfaces;
      }),
    );
    _connectivitySub = connectivity.onInterfacesChanged.listen(
      _handleInterfacesChanged,
      onError: (Object _) {},
    );
  }

  void _handleInterfacesChanged(Set<NetworkInterfaceType> next) {
    if (_disposed) return;
    final previous = _lastInterfaces;
    _lastInterfaces = next;
    if (previous != null && _sameInterfaces(previous, next)) return;
    _networkRevision++;
    _lastCheckedAt = null;
    if (!_isForeground) {
      _pendingCheckOnResume = true;
      return;
    }
    _scheduleDebouncedCheck();
  }

  void _scheduleDebouncedCheck() {
    _debounceTimer?.cancel();
    if (_disposed) return;
    _debounceTimer = Timer(debounce, () {
      _debounceTimer = null;
      if (_disposed || !_isForeground) return;
      unawaited(check(force: true));
    });
  }

  @override
  void setForeground(bool isForeground) {
    if (_disposed || _isForeground == isForeground) return;
    _isForeground = isForeground;
    if (!isForeground) {
      _networkRevision++;
      _debounceTimer?.cancel();
      _debounceTimer = null;
      _stopIdleTimer();
      return;
    }
    final hadPendingInterfaceChange = _pendingCheckOnResume;
    final shouldProbe =
        hadPendingInterfaceChange ||
        _state != ReachabilityState.online ||
        _hasPendingWork ||
        _isTtlExpired();
    _pendingCheckOnResume = false;
    if (shouldProbe) {
      unawaited(
        check(
          force:
              hadPendingInterfaceChange ||
              _hasPendingWork ||
              _state != ReachabilityState.online,
        ),
      );
    }
    _syncIdleTimer();
  }

  @override
  void setPendingWork(bool hasPending) {
    if (_disposed || _hasPendingWork == hasPending) return;
    _hasPendingWork = hasPending;
    _syncIdleTimer();
  }

  bool _isTtlExpired() {
    final last = _lastCheckedAt;
    if (last == null) return true;
    return _now().difference(last) >= ttl;
  }

  @override
  Future<bool> check({bool force = false}) {
    if (_disposed || !_isForeground) return Future.value(false);
    final active = _inFlight;
    if (active != null) {
      if (_probeRevision == _networkRevision) return active;
      return active.then((_) => check(force: true));
    }
    if (!force && _state == ReachabilityState.online && !_isTtlExpired()) {
      return Future.value(true);
    }
    final revision = _networkRevision;
    final task = _runProbe(revision);
    _probeRevision = revision;
    _inFlight = task;
    task.whenComplete(() {
      if (identical(_inFlight, task)) _inFlight = null;
    });
    return task;
  }

  Future<bool> _runProbe(int revision) async {
    final wasOffline = _state == ReachabilityState.offline;
    bool reachable;
    try {
      reachable = await _probe();
    } on Object {
      reachable = false;
    }
    if (_disposed || !_isForeground || revision != _networkRevision) {
      return false;
    }
    _lastCheckedAt = _now();
    final next = reachable
        ? ReachabilityState.online
        : ReachabilityState.offline;
    _setState(next);
    if (reachable && !_probeSuccesses.isClosed) {
      _probeSuccesses.add(wasOffline);
    }
    return reachable;
  }

  @override
  void reportReachable() {
    if (_disposed) return;
    _lastCheckedAt = _now();
    _setState(ReachabilityState.online);
  }

  @override
  void reportUnreachable() {
    if (_disposed) return;
    _lastCheckedAt = _now();
    _setState(ReachabilityState.offline);
  }

  void _setState(ReachabilityState next) {
    final changed = _state != next;
    _state = next;
    if (changed && !_stateChanges.isClosed) {
      _stateChanges.add(next);
    }
    _syncIdleTimer();
  }

  void _syncIdleTimer() {
    final interval = idleCheckInterval;
    final shouldRun =
        !_disposed &&
        _isForeground &&
        interval != null &&
        interval > Duration.zero &&
        (_state == ReachabilityState.offline || _hasPendingWork);
    if (!shouldRun) {
      _stopIdleTimer();
      return;
    }
    if (_idleTimer != null) return;
    _idleTimer = Timer.periodic(interval, (_) {
      if (_disposed || !_isForeground) {
        _stopIdleTimer();
        return;
      }
      unawaited(check(force: true));
    });
  }

  void _stopIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  static bool _sameInterfaces(
    Set<NetworkInterfaceType> a,
    Set<NetworkInterfaceType> b,
  ) => a.length == b.length && a.containsAll(b);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _stopIdleTimer();
    unawaited(_connectivitySub?.cancel());
    _connectivitySub = null;
    unawaited(_stateChanges.close());
    unawaited(_probeSuccesses.close());
  }
}
