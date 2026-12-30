import 'dart:async';

import 'package:app_flutter/app/sync/catalog_refresh_coordinator.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/menu/menu.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHomeRepository extends Fake implements HomeRepository {
  int loads = 0;
  Future<HomeFeed> Function()? handler;

  @override
  Future<HomeFeed> loadHome({bool forceRefresh = false}) async {
    loads++;
    final fn = handler;
    if (fn != null) return fn();
    return HomeFeed(generatedAt: DateTime.utc(2026, 12, 30), widgets: const []);
  }
}

class _FakeMenuRepository extends Fake implements MenuRepository {
  int loads = 0;
  Future<MenuCatalog> Function()? handler;

  @override
  Future<MenuCatalog> loadMenu({bool forceRefresh = false}) async {
    loads++;
    final fn = handler;
    if (fn != null) return fn();
    return MenuCatalog(
      generatedAt: DateTime.utc(2026, 12, 30),
      groups: const [],
    );
  }
}

void main() {
  test(
    'refresh from home or menu updates both and deduplicates concurrent runs',
    () async {
      final home = _FakeHomeRepository();
      final menu = _FakeMenuRepository();
      final gate = Completer<void>();
      var homeCallbacks = 0;
      var menuCallbacks = 0;

      home.handler = () async {
        await gate.future;
        return HomeFeed(
          generatedAt: DateTime.utc(2026, 12, 30),
          widgets: const [],
        );
      };
      menu.handler = () async {
        await gate.future;
        return MenuCatalog(
          generatedAt: DateTime.utc(2026, 12, 30),
          groups: const [],
        );
      };

      final coordinator = CatalogRefreshCoordinator(
        homeRepository: home,
        menuRepository: menu,
        onHomeSucceeded: () => homeCallbacks++,
        onMenuSucceeded: () => menuCallbacks++,
      );

      final fromHome = coordinator.refresh(CatalogRefreshOrigin.home);
      final fromMenu = coordinator.refresh(CatalogRefreshOrigin.menu);
      await pumpEventQueue();
      expect(home.loads, 1);
      expect(menu.loads, 1);

      gate.complete();
      await Future.wait([fromHome, fromMenu]);
      expect(homeCallbacks, 1);
      expect(menuCallbacks, 1);
    },
  );

  test(
    'isolates sibling failure so active tab never sees false error',
    () async {
      final home = _FakeHomeRepository();
      final menu = _FakeMenuRepository()
        ..handler = () async => throw const MenuUnavailableFailure();
      var homeSucceeded = 0;
      var menuSucceeded = 0;

      final coordinator = CatalogRefreshCoordinator(
        homeRepository: home,
        menuRepository: menu,
        onHomeSucceeded: () => homeSucceeded++,
        onMenuSucceeded: () => menuSucceeded++,
      );

      // Home succeeds even though Menu failed.
      await coordinator.refresh(CatalogRefreshOrigin.home);
      expect(homeSucceeded, 1);
      expect(menuSucceeded, 0);

      // Menu fails with its own error when Menu is the active tab.
      await expectLater(
        coordinator.refresh(CatalogRefreshOrigin.menu),
        throwsA(isA<MenuUnavailableFailure>()),
      );
      expect(homeSucceeded, 2);
    },
  );

  test(
    'a fresh read replaces a superseded read without racing its callbacks',
    () async {
      final gate = Completer<HomeFeed>();
      final home = _FakeHomeRepository()..handler = () => gate.future;
      final menu = _FakeMenuRepository();
      var confirmations = 0;
      final coordinator = CatalogRefreshCoordinator(
        homeRepository: home,
        menuRepository: menu,
        onHomeSucceeded: () => confirmations++,
      );

      final old = coordinator.refreshOne(CatalogRefreshOrigin.home);
      final cancellation = expectLater(
        old,
        throwsA(isA<HomeCancelledFailure>()),
      );
      home.handler = null;
      final newRead = coordinator.refreshOne(
        CatalogRefreshOrigin.home,
        restart: true,
      );
      expect(
        identical(newRead, coordinator.refreshOne(CatalogRefreshOrigin.home)),
        isTrue,
      );
      await newRead;
      gate.complete(
        HomeFeed(generatedAt: DateTime.utc(2026), widgets: const []),
      );
      await cancellation;
      expect(home.loads, 2);
      expect(confirmations, 1);
    },
  );
}
