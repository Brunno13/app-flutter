// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$SyncViewModel on SyncViewModelBase, Store {
  late final _$modulesAtom = Atom(
    name: 'SyncViewModelBase.modules',
    context: context,
  );

  @override
  ObservableList<SyncModuleSnapshot> get modules {
    _$modulesAtom.reportRead();
    return super.modules;
  }

  @override
  set modules(ObservableList<SyncModuleSnapshot> value) {
    _$modulesAtom.reportWrite(value, super.modules, () {
      super.modules = value;
    });
  }

  late final _$isOfflineAtom = Atom(
    name: 'SyncViewModelBase.isOffline',
    context: context,
  );

  @override
  bool get isOffline {
    _$isOfflineAtom.reportRead();
    return super.isOffline;
  }

  @override
  set isOffline(bool value) {
    _$isOfflineAtom.reportWrite(value, super.isOffline, () {
      super.isOffline = value;
    });
  }

  late final _$isBatchSyncingAtom = Atom(
    name: 'SyncViewModelBase.isBatchSyncing',
    context: context,
  );

  @override
  bool get isBatchSyncing {
    _$isBatchSyncingAtom.reportRead();
    return super.isBatchSyncing;
  }

  @override
  set isBatchSyncing(bool value) {
    _$isBatchSyncingAtom.reportWrite(value, super.isBatchSyncing, () {
      super.isBatchSyncing = value;
    });
  }

  late final _$feedbackAtom = Atom(
    name: 'SyncViewModelBase.feedback',
    context: context,
  );

  @override
  SyncFeedback? get feedback {
    _$feedbackAtom.reportRead();
    return super.feedback;
  }

  @override
  set feedback(SyncFeedback? value) {
    _$feedbackAtom.reportWrite(value, super.feedback, () {
      super.feedback = value;
    });
  }

  late final _$feedbackIdAtom = Atom(
    name: 'SyncViewModelBase.feedbackId',
    context: context,
  );

  @override
  int get feedbackId {
    _$feedbackIdAtom.reportRead();
    return super.feedbackId;
  }

  @override
  set feedbackId(int value) {
    _$feedbackIdAtom.reportWrite(value, super.feedbackId, () {
      super.feedbackId = value;
    });
  }

  late final _$checkReachabilityAsyncAction = AsyncAction(
    'SyncViewModelBase.checkReachability',
    context: context,
  );

  @override
  Future<void> checkReachability({bool force = false}) {
    return _$checkReachabilityAsyncAction.run(
      () => super.checkReachability(force: force),
    );
  }

  late final _$syncModuleAsyncAction = AsyncAction(
    'SyncViewModelBase.syncModule',
    context: context,
  );

  @override
  Future<void> syncModule(String moduleId) {
    return _$syncModuleAsyncAction.run(() => super.syncModule(moduleId));
  }

  late final _$syncAllAsyncAction = AsyncAction(
    'SyncViewModelBase.syncAll',
    context: context,
  );

  @override
  Future<void> syncAll() {
    return _$syncAllAsyncAction.run(() => super.syncAll());
  }

  late final _$SyncViewModelBaseActionController = ActionController(
    name: 'SyncViewModelBase',
    context: context,
  );

  @override
  void clearFeedback() {
    final _$actionInfo = _$SyncViewModelBaseActionController.startAction(
      name: 'SyncViewModelBase.clearFeedback',
    );
    try {
      return super.clearFeedback();
    } finally {
      _$SyncViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
modules: ${modules},
isOffline: ${isOffline},
isBatchSyncing: ${isBatchSyncing},
feedback: ${feedback},
feedbackId: ${feedbackId}
    ''';
  }
}
