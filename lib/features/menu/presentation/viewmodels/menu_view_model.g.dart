// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menu_view_model.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$MenuViewModel on MenuViewModelBase, Store {
  Computed<List<MenuGroup>>? _$filteredGroupsComputed;

  @override
  List<MenuGroup> get filteredGroups =>
      (_$filteredGroupsComputed ??= Computed<List<MenuGroup>>(
        () => super.filteredGroups,
        name: 'MenuViewModelBase.filteredGroups',
      )).value;

  late final _$catalogAtom = Atom(
    name: 'MenuViewModelBase.catalog',
    context: context,
  );

  @override
  MenuCatalog? get catalog {
    _$catalogAtom.reportRead();
    return super.catalog;
  }

  @override
  set catalog(MenuCatalog? value) {
    _$catalogAtom.reportWrite(value, super.catalog, () {
      super.catalog = value;
    });
  }

  late final _$isLoadingAtom = Atom(
    name: 'MenuViewModelBase.isLoading',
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
    name: 'MenuViewModelBase.failure',
    context: context,
  );

  @override
  MenuFailure? get failure {
    _$failureAtom.reportRead();
    return super.failure;
  }

  @override
  set failure(MenuFailure? value) {
    _$failureAtom.reportWrite(value, super.failure, () {
      super.failure = value;
    });
  }

  late final _$showInlineFailureAtom = Atom(
    name: 'MenuViewModelBase.showInlineFailure',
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

  late final _$searchQueryAtom = Atom(
    name: 'MenuViewModelBase.searchQuery',
    context: context,
  );

  @override
  String get searchQuery {
    _$searchQueryAtom.reportRead();
    return super.searchQuery;
  }

  @override
  set searchQuery(String value) {
    _$searchQueryAtom.reportWrite(value, super.searchQuery, () {
      super.searchQuery = value;
    });
  }

  late final _$loadAsyncAction = AsyncAction(
    'MenuViewModelBase.load',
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

  late final _$invalidateAndReloadAsyncAction = AsyncAction(
    'MenuViewModelBase.invalidateAndReload',
    context: context,
  );

  @override
  Future<void> invalidateAndReload({bool discard = true}) {
    return _$invalidateAndReloadAsyncAction.run(
      () => super.invalidateAndReload(discard: discard),
    );
  }

  late final _$MenuViewModelBaseActionController = ActionController(
    name: 'MenuViewModelBase',
    context: context,
  );

  @override
  void setSearchQuery(String value) {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.setSearchQuery',
    );
    try {
      return super.setSearchQuery(value);
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearSearch() {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.clearSearch',
    );
    try {
      return super.clearSearch();
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void dismissFailure() {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.dismissFailure',
    );
    try {
      return super.dismissFailure();
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void notifyExternalRefreshSucceeded() {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.notifyExternalRefreshSucceeded',
    );
    try {
      return super.notifyExternalRefreshSucceeded();
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void invalidate({bool pendingReload = false}) {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.invalidate',
    );
    try {
      return super.invalidate(pendingReload: pendingReload);
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo = _$MenuViewModelBaseActionController.startAction(
      name: 'MenuViewModelBase.reset',
    );
    try {
      return super.reset();
    } finally {
      _$MenuViewModelBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
catalog: ${catalog},
isLoading: ${isLoading},
failure: ${failure},
showInlineFailure: ${showInlineFailure},
searchQuery: ${searchQuery},
filteredGroups: ${filteredGroups}
    ''';
  }
}
