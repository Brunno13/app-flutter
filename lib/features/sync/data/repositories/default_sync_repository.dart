import 'dart:async';

import 'package:app_flutter/features/sync/data/persistence/sync_state_store.dart';
import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_module.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_repository.dart';
import 'package:app_flutter/shared/domain/network/cancellation_token.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/network_failure.dart' as net;
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:app_flutter/shared/domain/network/session_generation.dart';
import 'package:app_flutter/shared/domain/network/session_request_scope.dart';
import 'package:app_flutter/shared/domain/streams/watch_with_initial.dart';

class _SyncSession {
  _SyncSession(this.generation);

  final SessionGeneration generation;
  final cancellation = CancellationToken();
  final subscriptions = <StreamSubscription<bool>>[];
  final pending = <String>{};
  final inFlight = <String, Future<SyncModuleResult>>{};
  final errors = <String, SyncFailure>{};
  final cooldowns = <String, Duration>{};
  final rateLimits = <String, Duration>{};
  Map<String, DateTime> timestamps = {};
  StreamSubscription<Map<String, DateTime>>? storeSubscription;
  Future<SyncBatchResult>? manualBatch;
  Future<SyncBatchResult>? pendingBatch;

  void close() {
    cancellation.cancel();
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(storeSubscription?.cancel());
  }
}

/// Coordinates the foreground sync work and projects the active session's
/// queue and persisted timestamps into snapshots for the Synchronization Center.
class DefaultSyncRepository implements SyncRepository {
  DefaultSyncRepository({
    required List<SyncModule> modules,
    required this._currentSession,
    Stream<void>? sessionChanges,
    this._stateStore,
    ApiReachability? reachability,
    this._errorCooldown = const Duration(seconds: 30),
    bool initiallyForeground = true,
    DateTime Function()? now,
    Duration Function()? elapsed,
  }) : _modules = _indexModules(modules),
       _reachability = reachability,
       _isForeground = initiallyForeground,
       _now = now ?? DateTime.now,
       _elapsed = elapsed ?? _monotonicClock() {
    reachability?.setForeground(initiallyForeground);
    _bindSession();
    _sessionSubscription = sessionChanges?.listen((_) {
      if (_bindSession()) _confirmBeforeAutoSync();
    });
    if (reachability != null) {
      _reachabilitySubscription = reachability.watchState().listen((state) {
        if (_disposed) return;
        if (state == ReachabilityState.online) {
          _active?.errors.removeWhere(
            (_, error) => error is SyncOfflineFailure,
          );
        }
        _publish();
        if (state == ReachabilityState.online) _triggerAutoSync();
      });
      _probeSubscription = reachability.onProbeSucceeded.listen((wasOffline) {
        if (!wasOffline) _triggerAutoSync();
      });
    }
  }

  static Map<String, SyncModule> _indexModules(List<SyncModule> modules) {
    final ordered = [
      ...modules.where((module) => module.featured),
      ...modules.where((module) => !module.featured),
    ];
    final indexed = {for (final module in ordered) module.id: module};
    if (indexed.length != modules.length) {
      throw ArgumentError('Sync module IDs must be unique.');
    }
    return Map.unmodifiable(indexed);
  }

  static Duration Function() _monotonicClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  final Map<String, SyncModule> _modules;
  final SessionGeneration? Function() _currentSession;
  final SyncStateStore? _stateStore;
  final ApiReachability? _reachability;
  final Duration _errorCooldown;
  final DateTime Function() _now;
  final Duration Function() _elapsed;
  final _modulesController =
      StreamController<List<SyncModuleSnapshot>>.broadcast();
  final _pendingController = StreamController<int>.broadcast();

  _SyncSession? _active;
  StreamSubscription<void>? _sessionSubscription;
  StreamSubscription<ReachabilityState>? _reachabilitySubscription;
  StreamSubscription<bool>? _probeSubscription;
  int _publishedPendingCount = 0;
  Future<bool>? _recoveryProbe;
  bool _isForeground;
  bool _isLocked = false;
  bool _disposed = false;

  bool _bindSession() {
    if (_disposed) return false;
    final current = _currentSession();
    final previous = _active;
    if (previous == null && current == null ||
        previous?.generation.matches(current) == true) {
      return false;
    }
    previous?.close();
    _recoveryProbe = null;
    final session = current == null ? null : _SyncSession(current);
    _active = session;
    if (session != null) {
      _bindPending(session);
      _bindTimestamps(session);
    }
    _publish();
    return true;
  }

  void _bindPending(_SyncSession session) {
    for (final module in _modules.values) {
      if (module.hasPendingChanges(session.generation)) {
        session.pending.add(module.id);
      }
      final subscription = module
          .watchPendingChanges(session.generation)
          .listen((pending) {
            if (!_owns(session)) return;
            final changed = pending
                ? session.pending.add(module.id)
                : session.pending.remove(module.id);
            if (changed) _publish();
          }, onError: (Object _) {});
      session.subscriptions.add(subscription);
    }
  }

  void _bindTimestamps(_SyncSession session) {
    final store = _stateStore;
    if (store == null) return;
    final user = session.generation.userId;
    try {
      session.timestamps = store.loadAllForUser(user);
      session.storeSubscription = store.watchForUser(user).listen((timestamps) {
        if (!_owns(session)) return;
        session.timestamps = timestamps;
        _publish();
      }, onError: (Object _) {});
    } on Object {
      // An unavailable store does not prevent accessing the Central.
    }
  }

  bool _owns(_SyncSession session) =>
      !_disposed &&
      identical(session, _active) &&
      session.generation.matches(_currentSession());

  bool _canRun(_SyncSession session) =>
      _owns(session) && _isForeground && !_isLocked;

  @override
  int get pendingModulesCount {
    _bindSession();
    return _active?.pending.length ?? 0;
  }

  @override
  bool get isOffline => _reachability?.isOffline ?? false;

  @override
  bool get isBatchSyncing => _active?.manualBatch != null;

  @override
  List<SyncModuleSnapshot> get currentSnapshots {
    _bindSession();
    return _snapshots();
  }

  List<SyncModuleSnapshot> _snapshots() {
    final session = _active;
    return List.unmodifiable(
      _modules.values.map((module) {
        final id = module.id;
        final isPending = session?.pending.contains(id) ?? false;
        final failure = session?.errors[id];
        return SyncModuleSnapshot(
          id: id,
          featured: module.featured,
          iconSlug: module.iconSlug,
          title: module.title,
          scope: module.scope,
          hasPendingChanges: isPending,
          status: session?.inFlight.containsKey(id) == true
              ? SyncItemStatus.syncing
              : failure != null
              ? SyncItemStatus.error
              : isPending
              ? SyncItemStatus.pending
              : SyncItemStatus.synced,
          lastSyncedAt: session?.timestamps[id],
          failure: failure,
        );
      }),
    );
  }

  @override
  Stream<List<SyncModuleSnapshot>> watchModules() =>
      watchWithInitial(_modulesController.stream, () => currentSnapshots);

  @override
  Stream<int> watchPendingModulesCount() =>
      watchWithInitial(_pendingController.stream, () => pendingModulesCount);

  @override
  Stream<ReachabilityState> watchReachability() =>
      _reachability?.watchState() ?? Stream.value(ReachabilityState.unknown);

  @override
  Future<bool> checkReachability({bool force = false}) async =>
      _isForeground &&
      !_disposed &&
      (await _reachability?.check(force: force) ?? true);

  void _triggerAutoSync() {
    final session = _active;
    if (session == null ||
        !_canRun(session) ||
        _recoveryProbe != null ||
        session.pending.isEmpty ||
        _reachability?.state == ReachabilityState.offline) {
      return;
    }
    unawaited(syncPending());
  }

  void _confirmBeforeAutoSync() {
    final session = _active;
    if (session == null || !_canRun(session) || session.pending.isEmpty) return;
    final monitor = _reachability;
    if (monitor == null) {
      _triggerAutoSync();
      return;
    }
    final probe = monitor.check(force: true);
    if (identical(_recoveryProbe, probe)) return;
    _recoveryProbe = probe;
    unawaited(_completeRecoveryProbe(probe, session));
  }

  Future<void> _completeRecoveryProbe(
    Future<bool> probe,
    _SyncSession session,
  ) async {
    var reachable = false;
    try {
      reachable = await probe;
    } on Object {
      // A failed probe leaves pending work for the next connectivity signal.
    }
    if (!identical(_recoveryProbe, probe)) return;
    _recoveryProbe = null;
    if (reachable && _canRun(session)) _triggerAutoSync();
  }

  @override
  void setForeground(bool isForeground) {
    if (_disposed) return;
    _isForeground = isForeground;
    if (!isForeground) _recoveryProbe = null;
    _reachability?.setForeground(isForeground);
    if (isForeground) {
      _bindSession();
      _confirmBeforeAutoSync();
    }
  }

  @override
  void setBiometricLocked(bool isLocked) {
    if (_disposed || _isLocked == isLocked) return;
    _isLocked = isLocked;
    if (isLocked) {
      _recoveryProbe = null;
    } else {
      _bindSession();
      _confirmBeforeAutoSync();
    }
  }

  @override
  Future<SyncModuleResult> syncModule(String moduleId) async {
    _bindSession();
    final module = _modules[moduleId];
    final session = _active;
    if (module == null) {
      return _failed(moduleId, const SyncUnexpectedFailure());
    }
    if (session == null || !_canRun(session)) {
      return _failed(moduleId, const SyncCancelledFailure());
    }
    return _runModule(session, module);
  }

  Future<SyncModuleResult> _runModule(_SyncSession session, SyncModule module) {
    final id = module.id;
    if (!_canRun(session)) {
      return Future.value(_failed(id, const SyncCancelledFailure()));
    }
    final existing = session.inFlight[id];
    if (existing != null) return existing;
    if (isOffline) return Future.value(_failed(id, const SyncOfflineFailure()));
    final rateLimit = _rateLimit(session, id);
    if (rateLimit != null) return Future.value(_failed(id, rateLimit));

    final completion = Completer<SyncModuleResult>();
    session.inFlight[id] = completion.future;
    session.errors.remove(id);
    session.cooldowns.remove(id);
    _publish();
    unawaited(_executeModule(session, module, completion));
    return completion.future;
  }

  Future<void> _executeModule(
    _SyncSession session,
    SyncModule module,
    Completer<SyncModuleResult> completion,
  ) async {
    final id = module.id;
    final scope = SessionRequestScope(
      session: session.generation,
      cancellationToken: session.cancellation,
      canSend: () =>
          _canRun(session) &&
          identical(session.inFlight[id], completion.future),
    );
    SyncModuleResult result;
    try {
      await scope.run(() => module.sync(scope));
      if (!_owns(session)) throw const SyncCancelledFailure();
      _storeTimestamp(session, id, _now());
      if (module.hasPendingChanges(session.generation)) {
        session.pending.add(id);
      } else {
        session.pending.remove(id);
      }
      result = SyncModuleResult.success(moduleId: id);
    } on SyncFailure catch (error) {
      result = _recordFailure(session, id, error);
    } on net.CancelledFailure {
      result = _failed(id, const SyncCancelledFailure());
    } on Object {
      result = _recordFailure(session, id, const SyncUnexpectedFailure());
    } finally {
      session.inFlight.remove(id);
      if (_owns(session)) _publish();
    }
    completion.complete(result);
  }

  static SyncModuleResult _failed(String id, SyncFailure failure) =>
      SyncModuleResult.failure(moduleId: id, failure: failure);

  SyncModuleResult _recordFailure(
    _SyncSession session,
    String id,
    SyncFailure failure,
  ) {
    if (!_owns(session)) return _failed(id, const SyncCancelledFailure());
    if (failure is SyncCancelledFailure) return _failed(id, failure);
    if (failure is SyncOfflineFailure) _reachability?.reportUnreachable();
    session.errors[id] = failure;
    if (failure is SyncRateLimitedFailure) {
      final delay = failure.retryAfter;
      session.rateLimits[id] =
          _elapsed() +
          (delay != null && delay > Duration.zero ? delay : _errorCooldown);
    } else if (failure is! SyncOfflineFailure &&
        failure is! SyncTimedOutFailure &&
        failure is! SyncUnauthorizedFailure) {
      session.cooldowns[id] = _elapsed() + _errorCooldown;
    }
    return _failed(id, failure);
  }

  SyncRateLimitedFailure? _rateLimit(_SyncSession session, String id) {
    final until = session.rateLimits[id];
    if (until == null) return null;
    final remaining = until - _elapsed();
    if (remaining > Duration.zero) {
      return SyncRateLimitedFailure(retryAfter: remaining);
    }
    session.rateLimits.remove(id);
    return null;
  }

  bool _eligible(_SyncSession session, String id, bool ignoreCooldown) {
    if (!session.pending.contains(id) || _rateLimit(session, id) != null) {
      return false;
    }
    final until = session.cooldowns[id];
    return ignoreCooldown || until == null || _elapsed() >= until;
  }

  @override
  Future<SyncBatchResult> syncAll() {
    _bindSession();
    final session = _active;
    if (session == null || !_canRun(session)) {
      return Future.value(
        const SyncBatchResult(results: [], abortedByPrimary: true),
      );
    }
    return session.manualBatch ??
        _startBatch(session, _modules.values, manual: true);
  }

  @override
  Future<SyncBatchResult> syncPending({bool ignoreCooldown = false}) async {
    _bindSession();
    final session = _active;
    if (session == null || !_canRun(session)) {
      return const SyncBatchResult(results: []);
    }
    final pending = session.pendingBatch;
    SyncBatchResult? joined;
    if (pending != null) {
      joined = await pending;
      if (joined.abortedByPrimary || !_canRun(session)) return joined;
    }
    final eligible = _modules.values
        .where((module) => _eligible(session, module.id, ignoreCooldown))
        .toList();
    if (eligible.isEmpty) return joined ?? const SyncBatchResult(results: []);
    final next =
        await (session.pendingBatch ??
            _startBatch(session, eligible, manual: false));
    if (joined == null) return next;
    return SyncBatchResult(
      results: [...joined.results, ...next.results],
      abortedByPrimary: next.abortedByPrimary,
    );
  }

  Future<SyncBatchResult> _startBatch(
    _SyncSession session,
    Iterable<SyncModule> modules, {
    required bool manual,
  }) {
    final completion = Completer<SyncBatchResult>();
    if (manual) {
      session.manualBatch = completion.future;
    } else {
      session.pendingBatch = completion.future;
    }
    _publish();
    unawaited(_executeBatch(session, modules, completion, manual: manual));
    return completion.future;
  }

  Future<void> _executeBatch(
    _SyncSession session,
    Iterable<SyncModule> modules,
    Completer<SyncBatchResult> completion, {
    required bool manual,
  }) async {
    final results = <SyncModuleResult>[];
    var aborted = false;
    try {
      for (final module in modules) {
        if (!_canRun(session)) {
          aborted = true;
          break;
        }
        if (!manual && !session.pending.contains(module.id)) continue;
        final result = await _runModule(session, module);
        results.add(result);
        final failure = result.failure;
        if (failure is SyncUnauthorizedFailure ||
            failure is SyncOfflineFailure ||
            failure is SyncRateLimitedFailure ||
            failure is SyncTimedOutFailure && (!manual || module.featured)) {
          aborted = true;
          break;
        }
      }
    } finally {
      if (manual) {
        session.manualBatch = null;
      } else {
        session.pendingBatch = null;
      }
      if (_owns(session)) _publish();
    }
    completion.complete(
      SyncBatchResult(results: results, abortedByPrimary: aborted),
    );
  }

  @override
  Future<void> syncModuleIfPending(
    String moduleId, {
    bool ignoreCooldown = true,
  }) async {
    _bindSession();
    final session = _active;
    final module = _modules[moduleId];
    if (session == null ||
        module == null ||
        !_canRun(session) ||
        isOffline ||
        !_eligible(session, moduleId, ignoreCooldown)) {
      return;
    }
    final recovery = _recoveryProbe;
    if (recovery != null && !await recovery) return;
    if (_eligible(session, moduleId, ignoreCooldown)) {
      await _runModule(session, module);
    }
  }

  @override
  Future<void> beforeRequest(HttpRequest request) async {
    if (SessionRequestScope.current != null || request.bypassPendingSync) {
      return;
    }
    _bindSession();
    final session = _active;
    if (session == null || !_canRun(session) || session.pending.isEmpty) return;
    final recovery = _recoveryProbe;
    if (recovery != null) {
      final reachable = await recovery;
      if (!_canRun(session)) throw const net.CancelledFailure();
      if (!reachable) throw const net.UnavailableFailure(beforeSend: true);
    }
    if (isOffline) throw const net.UnavailableFailure(beforeSend: true);

    final batch = await syncPending();
    if (!_owns(session)) throw const net.CancelledFailure();
    final targetId = request.syncModuleId;
    for (final result in batch.results) {
      final failure = result.failure;
      if (failure == null) continue;
      if (failure is SyncUnauthorizedFailure && failure.sessionRevoked ||
          failure is SyncOfflineFailure ||
          failure is SyncTimedOutFailure ||
          result.moduleId == targetId) {
        throw _toNetworkFailure(failure);
      }
    }
    if (targetId != null && session.pending.contains(targetId)) {
      final failure = _rateLimit(session, targetId) ?? session.errors[targetId];
      if (failure != null) throw _toNetworkFailure(failure);
      throw const net.CancelledFailure();
    }
  }

  static net.NetworkFailure _toNetworkFailure(SyncFailure failure) {
    return switch (failure) {
      SyncUnauthorizedFailure(sessionRevoked: true) => const net.HttpFailure(
        401,
        errorCode: net.HttpFailure.sessionRevokedCode,
      ),
      SyncUnauthorizedFailure() => const net.HttpFailure(401),
      SyncOfflineFailure() => const net.UnavailableFailure(beforeSend: true),
      SyncTimedOutFailure(beforeSend: final beforeSend) => net.TimeoutFailure(
        beforeSend: beforeSend,
      ),
      SyncRateLimitedFailure(retryAfter: final wait) => net.HttpFailure(
        429,
        retryAfter: wait,
        errorCode: net.HttpFailure.rateLimitExceededCode,
      ),
      SyncConflictFailure() => const net.HttpFailure(409),
      SyncServerFailure() => const net.HttpFailure(500),
      SyncCancelledFailure() => const net.CancelledFailure(),
      SyncUnexpectedFailure() => const net.UnknownFailure(),
    };
  }

  void _storeTimestamp(_SyncSession session, String id, DateTime timestamp) {
    final utc = DateTime.fromMillisecondsSinceEpoch(
      timestamp.millisecondsSinceEpoch,
      isUtc: true,
    );
    _stateStore?.saveLastSyncedAt(session.generation.userId, id, utc);
    session.timestamps = {...session.timestamps, id: utc};
  }

  @override
  bool recordModuleSynced(String moduleId, {DateTime? syncedAt}) {
    _bindSession();
    final session = _active;
    if (session == null || !_owns(session) || !_modules.containsKey(moduleId)) {
      return false;
    }
    try {
      _storeTimestamp(session, moduleId, syncedAt ?? _now());
      session.errors.remove(moduleId);
      session.cooldowns.remove(moduleId);
    } on Object {
      session.errors[moduleId] = const SyncUnexpectedFailure();
      return false;
    } finally {
      _publish();
    }
    return true;
  }

  @override
  void clearSession() {
    _active?.close();
    _active = null;
    _recoveryProbe = null;
    try {
      _stateStore?.clear();
    } finally {
      _publish();
    }
  }

  void _publish() {
    if (_disposed) return;
    final count = _active?.pending.length ?? 0;
    if (count != _publishedPendingCount) {
      _publishedPendingCount = count;
      _reachability?.setPendingWork(count > 0);
      _pendingController.add(count);
    }
    _modulesController.add(_snapshots());
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _active?.close();
    _active = null;
    unawaited(_sessionSubscription?.cancel());
    unawaited(_reachabilitySubscription?.cancel());
    unawaited(_probeSubscription?.cancel());
    unawaited(_modulesController.close());
    unawaited(_pendingController.close());
  }
}
