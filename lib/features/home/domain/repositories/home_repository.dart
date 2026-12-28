import 'package:app_flutter/features/home/domain/models/home_feed.dart';

/// Contract for fetching Home summary widgets (`GET /app/home` and
/// `GET /app/home/{featureId}`, API Quarkus `v1.8.0` / AQK-28).
abstract interface class HomeRepository {
  /// Returns the ordered list of Home widgets for the active session.
  Future<HomeFeed> loadHome({bool forceRefresh = false});

  /// Reloads a single widget by [featureId] without affecting sibling cards.
  Future<HomeWidget> loadWidget(String featureId);

  /// Discards any in-memory cached feed immediately.
  void clearCache();
}
