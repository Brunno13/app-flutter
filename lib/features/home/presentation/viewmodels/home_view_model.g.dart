// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$HomeViewModel on HomeViewModelBase, Store {
  late final _$feedAtom = Atom(
    name: 'HomeViewModelBase.feed',
    context: context,
  );

  @override
  HomeFeed? get feed {
    _$feedAtom.reportRead();
    return super.feed;
  }

  @override
  set feed(HomeFeed? value) {
    _$feedAtom.reportWrite(value, super.feed, () {
      super.feed = value;
    });
  }

  late final _$isLoadingAtom = Atom(
    name: 'HomeViewModelBase.isLoading',
    context: context,
  );

  @override
  bool get isLoading {
    _$isLoadingAtom.reportRead();
    return super.isLoading;
  }

  @override
  set isLoading(bool value) {
    _$isLoadingAtom.reportWrite(value, super.isLoading, () {
      super.isLoading = value;
    });
  }

  late final _$failureAtom = Atom(
    name: 'HomeViewModelBase.failure',
    context: context,
  );

  @override
  HomeFailure? get failure {
    _$failureAtom.reportRead();
    return super.failure;
  }

  @override
  set failure(HomeFailure? value) {
    _$failureAtom.reportWrite(value, super.failure, () {
      super.failure = value;
    });
  }

  late final _$showInlineFailureAtom = Atom(
    name: 'HomeViewModelBase.showInlineFailure',
    context: context,
  );

  @override
  bool get showInlineFailure {
    _$showInlineFailureAtom.reportRead();
    return super.showInlineFailure;
  }

  @override
  set showInlineFailure(bool value) {
    _$showInlineFailureAtom.reportWrite(value, super.showInlineFailure, () {
      super.showInlineFailure = value;
    });
  }

  late final _$retryingFeatureIdsAtom = Atom(
    name: 'HomeViewModelBase.retryingFeatureIds',
    context: context,
  );

  @override
  ObservableSet<String> get retryingFeatureIds {
    _$retryingFeatureIdsAtom.reportRead();
    return super.retryingFeatureIds;
  }

  @override
  set retryingFeatureIds(ObservableSet<String> value) {
    _$retryingFeatureIdsAtom.reportWrite(value, super.retryingFeatureIds, () {
      super.retryingFeatureIds = value;
    });
  }

  late final _$widgetErrorsAtom = Atom(
    name: 'HomeViewModelBase.widgetErrors',
    context: context,
  );

  @override
  ObservableMap<String, HomeFailure> get widgetErrors {
    _$widgetErrorsAtom.reportRead();
    return super.widgetErrors;
  }

  @override
  set widgetErrors(ObservableMap<String, HomeFailure> value) {
    _$widgetErrorsAtom.reportWrite(value, super.widgetErrors, () {
      super.widgetErrors = value;
    });
  }

  late final _$loadAsyncAction = AsyncAction(
    'HomeViewModelBase.load',
    context: context,
  );

  @override
  Future<void> load({
    bool forceRefresh = true,
    bool reportFailureWhenCached = false,
    bool unified = false,
    bool restart = false,
  }) {
    return _$loadAsyncAction.run(
      () => super.load(
        forceRefresh: forceRefresh,
        reportFailureWhenCached: reportFailureWhenCached,
        unified: unified,
        restart: restart,
      ),
    );
  }

  late final _$retryWidgetAsyncAction = AsyncAction(
    'HomeViewModelBase.retryWidget',
    context: context,
  );

  @override
  Future<void> retryWidget(String featureId) {
    return _$retryWidgetAsyncAction.run(() => super.retryWidget(featureId));
  }

  late final _$invalidateAndReloadAsyncAction = AsyncAction(
    'HomeViewModelBase.invalidateAndReload',
    context: context,
  );

  @override
  Future<void> invalidateAndReload({bool discard = true}) {
    return _$invalidateAndReloadAsyncAction.run(
      () => super.invalidateAndReload(discard: discard),
    );
  }

  late final _$HomeViewModelBaseActionController = ActionController(
    name: 'HomeViewModelBase',
    context: context,
  );

  @override
  void dismissFailure() {
    final _$actionInfo = _$HomeViewModelBaseActionController.startAction(
      name: 'HomeViewModelBase.dismissFailure',
    );
    try {
      return super.dismissFailure();
    } finally {
      _$HomeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void notifyExternalRefreshSucceeded() {
    final _$actionInfo = _$HomeViewModelBaseActionController.startAction(
      name: 'HomeViewModelBase.notifyExternalRefreshSucceeded',
    );
    try {
      return super.notifyExternalRefreshSucceeded();
    } finally {
      _$HomeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void invalidate({bool pendingReload = false}) {
    final _$actionInfo = _$HomeViewModelBaseActionController.startAction(
      name: 'HomeViewModelBase.invalidate',
    );
    try {
      return super.invalidate(pendingReload: pendingReload);
    } finally {
      _$HomeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo = _$HomeViewModelBaseActionController.startAction(
      name: 'HomeViewModelBase.reset',
    );
    try {
      return super.reset();
    } finally {
      _$HomeViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
feed: ${feed},
isLoading: ${isLoading},
failure: ${failure},
showInlineFailure: ${showInlineFailure},
retryingFeatureIds: ${retryingFeatureIds},
widgetErrors: ${widgetErrors}
    ''';
  }
}
