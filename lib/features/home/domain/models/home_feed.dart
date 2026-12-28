import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';

/// Health status of a single Home summary widget (`HomeWidgetResponse.status`).
enum HomeWidgetStatus { ok, unavailable }

/// Standardized Home summary feed returned by `GET /app/home` (AQK-28).
class HomeFeed {
  const HomeFeed({required this.generatedAt, required this.widgets});

  final DateTime generatedAt;

  /// Ordered exactly as returned by the server (never re-sorted locally).
  final List<HomeWidget> widgets;

  /// Returns a copy of this feed with [updated] replacing the widget sharing
  /// its `featureId`, preserving server order.
  HomeFeed replaceWidget(HomeWidget updated) {
    final next = <HomeWidget>[];
    for (final widget in widgets) {
      next.add(widget.featureId == updated.featureId ? updated : widget);
    }
    return HomeFeed(
      generatedAt: generatedAt,
      widgets: List<HomeWidget>.unmodifiable(next),
    );
  }

  /// Returns a copy of this feed without the widget matching [featureId].
  HomeFeed removeWidget(String featureId) {
    final next = widgets.where((w) => w.featureId != featureId).toList();
    return HomeFeed(
      generatedAt: generatedAt,
      widgets: List<HomeWidget>.unmodifiable(next),
    );
  }
}

/// Standardized Home widget envelope (`HomeWidgetResponse`, API Quarkus
/// `v1.8.0`).
class HomeWidget {
  const HomeWidget({
    required this.featureId,
    required this.title,
    required this.icon,
    required this.order,
    required this.status,
    required this.schemaVersion,
    this.actionLabel,
    this.minAppVersion,
    this.badgeCount,
    this.badgeTone,
    this.updatedAt,
    this.summary,
  });

  final String featureId;
  final String title;
  final String icon;
  final String? actionLabel;
  final int order;
  final AppVersion? minAppVersion;
  final HomeWidgetStatus status;
  final int? schemaVersion;
  final int? badgeCount;
  final FeatureBadgeTone? badgeTone;
  final DateTime? updatedAt;
  final Map<String, Object?>? summary;

  /// A declared minimum requires a known compatible installed version.
  bool requiresUpdate(AppVersion? installedVersion) {
    final requiredVersion = minAppVersion;
    return requiredVersion != null &&
        (installedVersion == null ||
            requiredVersion.isNewerThan(installedVersion));
  }
}
