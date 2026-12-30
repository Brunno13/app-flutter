import 'dart:async';

import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';

enum CatalogRefreshOrigin { home, menu }

/// Shares live catalog reads between screen loads, manual refresh, and the
/// Synchronization Center. Each catalog writes through its own repository.
class CatalogRefreshCoordinator {
  CatalogRefreshCoordinator({
    required this.homeRepository,
    required this.menuRepository,
    this.onHomeSucceeded,
    this.onMenuSucceeded,
  });

  final HomeRepository homeRepository;
  final MenuRepository menuRepository;
  void Function()? onHomeSucceeded;
  void Function()? onMenuSucceeded;

  final _inFlight = <CatalogRefreshOrigin, Future<void>>{};

  void reset() {
    _inFlight.clear();
  }

  /// Refreshes both snapshots, exposing only the result of the caller's tab.
  Future<void> refresh(CatalogRefreshOrigin origin) async {
    final sibling = origin == CatalogRefreshOrigin.home
        ? CatalogRefreshOrigin.menu
        : CatalogRefreshOrigin.home;
    await Future.wait([
      refreshOne(origin),
      refreshOne(sibling).onError((Object _, StackTrace _) {}),
    ]);
  }

  /// Joins an existing read even if it was started by a different screen.
  Future<void> refreshOne(CatalogRefreshOrigin origin, {bool restart = false}) {
    final active = restart ? null : _inFlight[origin];
    if (active != null) return active;
    final completion = Completer<void>();
    _inFlight[origin] = completion.future;
    unawaited(_load(origin, completion));
    return completion.future;
  }

  Future<void> _load(
    CatalogRefreshOrigin origin,
    Completer<void> completion,
  ) async {
    try {
      switch (origin) {
        case CatalogRefreshOrigin.home:
          await homeRepository.loadHome(forceRefresh: true);
          if (!identical(_inFlight[origin], completion.future)) {
            throw const HomeCancelledFailure();
          }
          onHomeSucceeded?.call();
        case CatalogRefreshOrigin.menu:
          await menuRepository.loadMenu(forceRefresh: true);
          if (!identical(_inFlight[origin], completion.future)) {
            throw const MenuCancelledFailure();
          }
          onMenuSucceeded?.call();
      }
      completion.complete();
    } on Object catch (error, stack) {
      completion.completeError(error, stack);
    } finally {
      if (identical(_inFlight[origin], completion.future)) {
        _inFlight.remove(origin);
      }
    }
  }
}
