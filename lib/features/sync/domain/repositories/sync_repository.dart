import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';

/// Application contract coordinating offline-first synchronization across
/// registered [SyncModule]s.
///
/// Pure Dart: exposes reactive module snapshots, pending module count (never
/// raw database row count), reachability state, manual sync actions,
/// automatic recovery sync and pre-request guards.
abstract interface class SyncRepository {
  /// Current ordered list of module snapshots (`featured` first).
  List<SyncModuleSnapshot> get currentSnapshots;

  /// Number of distinct registered modules currently reporting pending changes.
  int get pendingModulesCount;

  /// True while the backend API is confirmed unreachable.
  bool get isOffline;

  /// True while a global `Sync all` batch execution is running.
  bool get isBatchSyncing;

  /// Emits ordered snapshots immediately and on every status or data change.
  Stream<List<SyncModuleSnapshot>> watchModules();

  /// Emits [pendingModulesCount] immediately and on every change.
  Stream<int> watchPendingModulesCount();

  /// Emits the confirmed API reachability state immediately and on change.
  Stream<ReachabilityState> watchReachability();

  /// Checks API reachability now (respects TTL unless [force] is `true`).
  Future<bool> checkReachability({bool force = false});

  /// Manually synchronizes a single module. Duplicate concurrent calls for the
  /// same module are ignored safely.
  Future<SyncModuleResult> syncModule(String moduleId);

  /// Executes `Sync all`: featured modules first, then remaining modules.
  /// Stops on primary session/offline/timeout/rate-limit failure; isolates
  /// per-module errors on non-primary items.
  Future<SyncBatchResult> syncAll();

  /// Synchronizes only modules with pending changes, respecting per-module
  /// error cooldown unless [ignoreCooldown] is `true`.
  Future<SyncBatchResult> syncPending({bool ignoreCooldown = false});

  /// Lightweight non-blocking hook invoked when opening a feature by
  /// [moduleId]. No-op when the module is unregistered or has no pending work.
  Future<void> syncModuleIfPending(
    String moduleId, {
    bool ignoreCooldown = true,
  });

  /// Centralized transport hook executed before sending non-excluded requests.
  /// Runs in `O(1)` when no modules have pending changes, guards against
  /// re-entrancy via a dedicated Zone, and applies the hybrid failure policy.
  Future<void> beforeRequest(HttpRequest request);

  /// Records a live synchronization timestamp for [moduleId] (for example when
  /// the initial post-login Profile + Menu + Home cycle completes live).
  bool recordModuleSynced(String moduleId, {DateTime? syncedAt});

  /// Updates whether the app is currently in foreground (no background sync).
  void setForeground(bool isForeground);

  /// Clears runtime error/cooldown state and persisted sync timestamps for the
  /// current session scope (logout, account switch, `401 SESSION_REVOKED`).
  void clearSession();

  /// Updates whether the cold-start biometric lock is currently active.
  /// Unlocking while in foreground allows pending auto-sync to proceed.
  void setBiometricLocked(bool isLocked);

  void dispose();
}
