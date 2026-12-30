import 'dart:async';

import 'package:app_flutter/features/sync/domain/errors/sync_failure.dart';
import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/domain/repositories/sync_repository.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:mobx/mobx.dart';

part 'sync_view_model.g.dart';

/// MobX feedback effect emitted after a manual synchronization completes.
enum SyncFeedbackKind { itemSucceeded, itemFailed, allSucceeded, allPartial }

class SyncFeedback {
  const SyncFeedback({
    required this.kind,
    this.moduleId,
    this.moduleTitle,
    this.isPrimary = false,
  });

  final SyncFeedbackKind kind;
  final String? moduleId;
  final String? moduleTitle;
  final bool isPrimary;
}

/// Presentation view-model for the Synchronization Center screen (`Sincronização`).
///
/// Consumes only the pure-Dart [SyncRepository] contract and tracks transient
/// feedback effects separately from durable observable state.
class SyncViewModel = SyncViewModelBase with _$SyncViewModel;

abstract class SyncViewModelBase with Store {
  SyncViewModelBase(this._repository) {
    modules = ObservableList<SyncModuleSnapshot>.of(
      _repository.currentSnapshots,
    );
    isOffline = _repository.isOffline;
    isBatchSyncing = _repository.isBatchSyncing;
    _subscribe();
  }

  final SyncRepository _repository;
  StreamSubscription<List<SyncModuleSnapshot>>? _modulesSub;
  StreamSubscription<ReachabilityState>? _reachabilitySub;
  bool _disposed = false;
  final _manualModules = <String>{};
  bool _manualBatch = false;

  static bool _isSilent(SyncFailure? failure) =>
      failure is SyncCancelledFailure ||
      failure is SyncUnauthorizedFailure && failure.sessionRevoked;

  void _subscribe() {
    _modulesSub = _repository.watchModules().listen((next) {
      if (_disposed) return;
      runInAction(() {
        modules = ObservableList<SyncModuleSnapshot>.of(next);
        isBatchSyncing = _repository.isBatchSyncing;
      });
    }, onError: (Object _) {});
    _reachabilitySub = _repository.watchReachability().listen((state) {
      if (_disposed) return;
      runInAction(() {
        isOffline = state == ReachabilityState.offline;
      });
    }, onError: (Object _) {});
  }

  @observable
  ObservableList<SyncModuleSnapshot> modules =
      ObservableList<SyncModuleSnapshot>();

  @observable
  bool isOffline = false;

  @observable
  bool isBatchSyncing = false;

  @observable
  SyncFeedback? feedback;

  @observable
  int feedbackId = 0;

  /// Rechecks API reachability on screen entry or pull-to-refresh.
  @action
  Future<void> checkReachability({bool force = false}) async {
    if (_disposed) return;
    await _repository.checkReachability(force: force);
  }

  @action
  Future<void> syncModule(String moduleId) async {
    if (_disposed || isOffline || isBatchSyncing || _manualBatch) return;
    final snapshot = modules.where((item) => item.id == moduleId).firstOrNull;
    if (snapshot == null ||
        snapshot.status == SyncItemStatus.syncing ||
        !_manualModules.add(moduleId)) {
      return;
    }

    try {
      final result = await _repository.syncModule(moduleId);
      if (_disposed || _isSilent(result.failure)) return;
      _emitFeedback(
        SyncFeedback(
          kind: result.succeeded
              ? SyncFeedbackKind.itemSucceeded
              : SyncFeedbackKind.itemFailed,
          moduleId: moduleId,
          moduleTitle: snapshot.title,
          isPrimary: snapshot.id == appConfigSyncModuleId,
        ),
      );
    } finally {
      _manualModules.remove(moduleId);
    }
  }

  @action
  Future<void> syncAll() async {
    if (_disposed ||
        isOffline ||
        isBatchSyncing ||
        _manualBatch ||
        _manualModules.isNotEmpty ||
        modules.any((item) => item.status == SyncItemStatus.syncing)) {
      return;
    }
    _manualBatch = true;
    try {
      final batch = await _repository.syncAll();
      if (_disposed || batch.results.isEmpty) return;
      final failed = batch.results.where(
        (result) => result.failure != null && !_isSilent(result.failure),
      );
      if (failed.any((result) => result.moduleId == appConfigSyncModuleId)) {
        _emitFeedback(
          const SyncFeedback(
            kind: SyncFeedbackKind.itemFailed,
            isPrimary: true,
          ),
        );
      } else if (failed.isNotEmpty) {
        _emitFeedback(const SyncFeedback(kind: SyncFeedbackKind.allPartial));
      } else if (batch.allSucceeded) {
        _emitFeedback(const SyncFeedback(kind: SyncFeedbackKind.allSucceeded));
      }
    } finally {
      _manualBatch = false;
    }
  }

  void _emitFeedback(SyncFeedback effect) {
    runInAction(() {
      feedback = effect;
      feedbackId++;
    });
  }

  @action
  void clearFeedback() {
    if (_disposed) return;
    feedback = null;
  }

  void dispose() {
    _disposed = true;
    unawaited(_modulesSub?.cancel());
    _modulesSub = null;
    unawaited(_reachabilitySub?.cancel());
    _reachabilitySub = null;
  }
}
