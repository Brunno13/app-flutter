import 'dart:async';

import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/features/menu/domain/repositories/menu_repository.dart';
import 'package:mobx/mobx.dart';

part 'menu_view_model.g.dart';

/// Session-scoped MobX view-model for the dynamic Menu screen (`M2`).
///
/// Fetches `GET /app/menu`, preserves server ordering, filters groups/items
/// locally by [searchQuery], discards stale in-flight responses and never
/// triggers automatic retry loops on `429 RATE_LIMIT_EXCEEDED`.
class MenuViewModel = MenuViewModelBase with _$MenuViewModel;

abstract class MenuViewModelBase with Store {
  MenuViewModelBase(
    this._repository, {
    this.refreshCatalog,
    this.refreshSingle,
  }) {
    catalog = _repository.readCachedMenu();
    _subscribe();
  }

  final MenuRepository _repository;
  StreamSubscription<MenuCatalog?>? _catalogSubscription;

  /// Optional unified manual refresh hook that synchronizes Menu and Home
  /// together in ObjectBox (wired by the composition root).
  final Future<void> Function()? refreshCatalog;
  final Future<void> Function({required bool restart})? refreshSingle;

  int _requestId = 0;
  bool _disposed = false;

  void _subscribe() {
    unawaited(_catalogSubscription?.cancel());
    _catalogSubscription = _repository.watchMenu().listen((next) {
      if (_disposed) return;
      runInAction(() => catalog = next);
    }, onError: (Object _) {});
  }

  @observable
  MenuCatalog? catalog;

  @observable
  bool isLoading = false;

  @observable
  MenuFailure? failure;

  /// True when an inline failure banner should be shown above cached catalog
  /// groups (for example after an explicit pull-to-refresh or manual retry).
  @observable
  bool showInlineFailure = false;

  @observable
  String searchQuery = '';

  @computed
  List<MenuGroup> get filteredGroups {
    final current = catalog;
    if (current == null) return const [];
    final normalized = searchQuery.trim().toLowerCase();
    if (normalized.isEmpty) return current.groups;

    final matchedGroups = <MenuGroup>[];
    for (final group in current.groups) {
      final matchedItems = <MenuItem>[];
      for (final item in group.items) {
        final inTitle = item.title.toLowerCase().contains(normalized);
        final inDescription =
            item.description?.toLowerCase().contains(normalized) ?? false;
        if (inTitle || inDescription) {
          matchedItems.add(item);
        }
      }
      if (matchedItems.isNotEmpty) {
        matchedGroups.add(
          MenuGroup(
            id: group.id,
            title: group.title,
            description: group.description,
            order: group.order,
            items: List<MenuItem>.unmodifiable(matchedItems),
          ),
        );
      }
    }
    return List<MenuGroup>.unmodifiable(matchedGroups);
  }

  @action
  void setSearchQuery(String value) {
    searchQuery = value;
  }

  @action
  void clearSearch() {
    searchQuery = '';
  }

  @action
  Future<void> load({
    bool forceRefresh = true,
    bool reportFailureWhenCached = false,
    bool unified = false,
    bool restart = false,
  }) async {
    if (_disposed) return;
    final requestId = ++_requestId;
    isLoading = true;
    failure = null;
    showInlineFailure = false;
    try {
      final refresh = refreshCatalog;
      final single = refreshSingle;
      if (unified && refresh != null) {
        await refresh();
      } else if (forceRefresh && single != null) {
        await single(restart: restart);
      } else {
        await _repository.loadMenu(forceRefresh: forceRefresh);
      }
      if (_disposed || requestId != _requestId) return;
      catalog = _repository.readCachedMenu();
    } on MenuFailure catch (error) {
      if (_disposed || requestId != _requestId) return;
      if (error is MenuUnauthorizedFailure ||
          error is MenuFeatureDisabledFailure ||
          error is MenuFeatureAccessDeniedFailure) {
        catalog = null;
      }
      failure = error;
      showInlineFailure = catalog == null || reportFailureWhenCached;
    } on Object {
      if (_disposed || requestId != _requestId) return;
      failure = const MenuUnexpectedFailure();
      showInlineFailure = catalog == null || reportFailureWhenCached;
    } finally {
      if (!_disposed && requestId == _requestId) {
        isLoading = false;
      }
    }
  }

  /// Dismisses the inline failure banner while keeping cached catalog data
  /// intact.
  @action
  void dismissFailure() {
    if (_disposed) return;
    failure = null;
    showInlineFailure = false;
  }

  /// Clears transient errors after an external unified refresh succeeded for
  /// this catalog (for example when triggered from the Home tab).
  @action
  void notifyExternalRefreshSucceeded() {
    if (_disposed) return;
    failure = null;
    showInlineFailure = false;
    catalog = _repository.readCachedMenu();
  }

  void _clearCatalog({required bool isLoading}) {
    _requestId++;
    _repository.cancelPending();
    catalog = _repository.readCachedMenu();
    this.isLoading = isLoading;
    failure = null;
    showInlineFailure = false;
  }

  /// Rebinds the active locale and refreshes displayed catalog data without issuing a network
  /// request, preserving [searchQuery] and discarding any in-flight responses
  /// from prior revisions.
  ///
  /// Set [pendingReload] to `true` when the caller will reload immediately
  /// after the session is ready so the view stays in its loading state.
  @action
  void invalidate({bool pendingReload = false}) {
    if (_disposed) return;
    _clearCatalog(isLoading: pendingReload);
    _subscribe();
  }

  @action
  Future<void> invalidateAndReload({bool discard = true}) async {
    if (_disposed) return;
    if (discard) _repository.clearCache();
    _clearCatalog(isLoading: true);
    _subscribe();
    await load(restart: true);
  }

  @action
  void reset() {
    _clearCatalog(isLoading: false);
    catalog = null;
    searchQuery = '';
  }

  void dispose() {
    _disposed = true;
    _requestId++;
    unawaited(_catalogSubscription?.cancel());
    _catalogSubscription = null;
  }
}
