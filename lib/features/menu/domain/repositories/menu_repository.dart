import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';

/// Contract for fetching and invalidating the dynamic Menu catalog
/// (`GET /app/menu`, API Quarkus `v1.8.0` / AQK-28).
abstract interface class MenuRepository {
  /// Returns the ordered menu catalog for the active session.
  ///
  /// When [forceRefresh] is `false`, implementations may serve a strictly
  /// session-scoped in-memory cache that is cleared on logout, account change
  /// or `401 SESSION_REVOKED`.
  Future<MenuCatalog> loadMenu({bool forceRefresh = false});

  /// Discards any in-memory cached catalog immediately.
  void clearCache();
}
