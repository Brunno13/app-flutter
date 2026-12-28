import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';

/// Dynamic feature menu catalog returned by `GET /app/menu` (AQK-28).
class MenuCatalog {
  const MenuCatalog({required this.generatedAt, required this.groups});

  final DateTime generatedAt;

  /// Ordered exactly as returned by the server (never re-sorted locally).
  final List<MenuGroup> groups;
}

/// A group of related feature entries inside [MenuCatalog].
class MenuGroup {
  const MenuGroup({
    required this.id,
    required this.title,
    required this.order,
    required this.items,
    this.description,
  });

  final String id;
  final String title;
  final String? description;
  final int order;

  /// Ordered exactly as returned by the server (never re-sorted locally).
  final List<MenuItem> items;
}

/// A single dynamic feature entry returned by `GET /app/menu`.
class MenuItem {
  const MenuItem({
    required this.featureId,
    required this.title,
    required this.icon,
    required this.order,
    this.description,
    this.minAppVersion,
    this.badgeCount,
    this.badgeTone,
  });

  final String featureId;
  final String title;
  final String? description;
  final String icon;
  final int order;

  /// Minimum semantic app version required by the feature (`MAJOR.MINOR.PATCH`).
  final AppVersion? minAppVersion;

  /// Optional counter shown in a badge when non-null.
  final int? badgeCount;

  /// Optional semantic tone for [badgeCount] (`primary` default on server).
  final FeatureBadgeTone? badgeTone;

  /// A declared minimum requires a known compatible installed version.
  bool requiresUpdate(AppVersion? installedVersion) {
    final requiredVersion = minAppVersion;
    return requiredVersion != null &&
        (installedVersion == null ||
            requiredVersion.isNewerThan(installedVersion));
  }
}
