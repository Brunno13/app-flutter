import 'package:app_flutter/features/home/domain/models/home_feed.dart';

/// Contract for fetching Home summary widgets (`GET /app/home` and
/// `GET /app/home/{featureId}`, API Quarkus `v1.8.0` / AQK-28).
abstract interface class HomeRepository {
  /// Reads the latest Home feed persisted in the internal database for the
  /// signed-in account and active language, or `null` when none is cached.
  HomeFeed? readCachedHome();

  /// Observes the Home feed persisted in the internal database for the
  /// signed-in account and active language, emitting the current value
  /// immediately and every update written by network synchronization.
  Stream<HomeFeed?> watchHome();

  /// Returns the ordered list of Home widgets for the active session,
  /// updating the internal database first on network refresh.
  Future<HomeFeed> loadHome({bool forceRefresh = false});

  /// Reloads a single widget by [featureId] without affecting sibling cards,
  /// updating the internal database first when a feed snapshot exists.
  Future<HomeWidget> loadWidget(String featureId);

  /// Retires in-flight reads on a locale change without deleting translations.
  void cancelPending();

  /// Discards any cached feed (in memory and in the internal database).
  void clearCache();
}
