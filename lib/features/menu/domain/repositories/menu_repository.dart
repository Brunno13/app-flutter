import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';

/// Contract for fetching and invalidating the dynamic Menu catalog
/// (`GET /app/menu`, API Quarkus `v1.8.0` / AQK-28).
abstract interface class MenuRepository {
  /// Reads the latest catalog persisted in the internal database for the
  /// signed-in account and active language, or `null` when none is cached.
  MenuCatalog? readCachedMenu();

  /// Observes the catalog persisted in the internal database for the
  /// signed-in account and active language, emitting the current value
  /// immediately and every update written by network synchronization.
  Stream<MenuCatalog?> watchMenu();

  /// Returns the ordered menu catalog for the active session, updating the
  /// internal database first on network refresh.
  Future<MenuCatalog> loadMenu({bool forceRefresh = false});

  /// Retires in-flight reads on a locale change without deleting translations.
  void cancelPending();

  /// Discards any cached catalog (in memory and in the internal database).
  void clearCache();
}
