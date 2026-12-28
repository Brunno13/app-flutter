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
  MenuViewModelBase(this._repository);

  final MenuRepository _repository;

  int _requestId = 0;
  bool _disposed = false;

  @observable
  MenuCatalog? catalog;

  @observable
  bool isLoading = false;

  @observable
  MenuFailure? failure;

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
  Future<void> load({bool forceRefresh = false}) async {
    if (_disposed) return;
    final requestId = ++_requestId;
    isLoading = true;
    failure = null;
    try {
      final result = await _repository.loadMenu(forceRefresh: forceRefresh);
      if (_disposed || requestId != _requestId) return;
      catalog = result;
    } on MenuFailure catch (error) {
      if (_disposed || requestId != _requestId) return;
      if (error is MenuUnauthorizedFailure) {
        catalog = null;
      }
      failure = error;
    } on Object {
      if (_disposed || requestId != _requestId) return;
      failure = const MenuUnexpectedFailure();
    } finally {
      if (!_disposed && requestId == _requestId) {
        isLoading = false;
      }
    }
  }

  @action
  Future<void> invalidateAndReload() async {
    if (_disposed) return;
    _repository.clearCache();
    catalog = null;
    await load(forceRefresh: true);
  }

  @action
  void reset() {
    _requestId++;
    _repository.clearCache();
    catalog = null;
    isLoading = false;
    failure = null;
    searchQuery = '';
  }

  void dispose() {
    _disposed = true;
    _requestId++;
  }
}
