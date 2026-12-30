import 'dart:convert';

import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/network/iso_utc_parser.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';

/// Strictly parses `GET /app/menu` JSON responses (API Quarkus `v1.8.0`)
/// preserving the exact group and item order returned by the server.
abstract final class MenuResponseMapper {
  /// Persist only fields used by the catalog. Never store a wire envelope.
  static String encodeCatalog(MenuCatalog catalog) => jsonEncode({
    'generatedAt': catalog.generatedAt.toUtc().toIso8601String(),
    'groups': [
      for (final group in catalog.groups)
        {
          'id': group.id,
          'title': group.title,
          'description': group.description,
          'order': group.order,
          'items': [
            for (final item in group.items)
              {
                'featureId': item.featureId,
                'title': item.title,
                'description': item.description,
                'icon': item.icon,
                'order': item.order,
                'minAppVersion': item.minAppVersion?.toString(),
                'badgeCount': item.badgeCount,
                'badgeTone': item.badgeTone?.name,
              },
          ],
        },
    ],
  });

  static MenuCatalog parseCatalog(String rawBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw const MenuUnexpectedFailure();
    }
    if (decoded is! Map<Object?, Object?>) {
      throw const MenuUnexpectedFailure();
    }

    final generatedAt = parseIsoUtcInstant(decoded['generatedAt']);
    final rawGroups = decoded['groups'];
    if (generatedAt == null || rawGroups is! List<Object?>) {
      throw const MenuUnexpectedFailure();
    }

    final groups = <MenuGroup>[];
    for (final entry in rawGroups) {
      groups.add(_parseGroup(entry));
    }

    return MenuCatalog(
      generatedAt: generatedAt,
      groups: List<MenuGroup>.unmodifiable(groups),
    );
  }

  static MenuGroup _parseGroup(Object? raw) {
    if (raw is! Map<Object?, Object?>) throw const MenuUnexpectedFailure();
    final id = _requireNonEmptyString(raw['id']);
    final title = _requireNonEmptyString(raw['title']);
    final description = _optionalTrimmedString(raw['description']);
    final order = _requireInt(raw['order']);
    final rawItems = raw['items'];
    if (rawItems is! List<Object?>) throw const MenuUnexpectedFailure();

    final items = <MenuItem>[];
    for (final entry in rawItems) {
      items.add(_parseItem(entry));
    }

    return MenuGroup(
      id: id,
      title: title,
      description: description,
      order: order,
      items: List<MenuItem>.unmodifiable(items),
    );
  }

  static MenuItem _parseItem(Object? raw) {
    if (raw is! Map<Object?, Object?>) throw const MenuUnexpectedFailure();
    final featureId = _requireSafeSlug(raw['featureId']);
    final title = _requireNonEmptyString(raw['title']);
    final description = _optionalTrimmedString(raw['description']);
    final icon = _optionalSafeSlug(raw['icon']) ?? '';
    final order = _requireInt(raw['order']);
    final rawMinVersion = raw['minAppVersion'];
    final minAppVersion = rawMinVersion is String
        ? AppVersion.tryParse(rawMinVersion)
        : null;
    if (rawMinVersion != null && minAppVersion == null) {
      throw const MenuUnexpectedFailure();
    }
    final badgeCount = _optionalInt(raw['badgeCount']);
    final parsedTone = parseFeatureBadgeTone(raw['badgeTone']);
    final badgeTone = badgeCount == null
        ? null
        : (parsedTone ?? FeatureBadgeTone.primary);

    return MenuItem(
      featureId: featureId,
      title: title,
      description: description,
      icon: icon,
      order: order,
      minAppVersion: minAppVersion,
      badgeCount: badgeCount,
      badgeTone: badgeTone,
    );
  }

  static String _requireNonEmptyString(Object? value) {
    if (value is! String) throw const MenuUnexpectedFailure();
    final trimmed = value.trim();
    if (trimmed.isEmpty) throw const MenuUnexpectedFailure();
    return trimmed;
  }

  static String? _optionalTrimmedString(Object? value) {
    if (value == null) return null;
    if (value is! String) throw const MenuUnexpectedFailure();
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _requireSafeSlug(Object? value) {
    if (value is! String) throw const MenuUnexpectedFailure();
    final trimmed = value.trim();
    if (!safeFeatureSlugPattern.hasMatch(trimmed)) {
      throw const MenuUnexpectedFailure();
    }
    return trimmed;
  }

  static String? _optionalSafeSlug(Object? value) {
    if (value == null) return null;
    if (value is! String) return null;
    final trimmed = value.trim();
    if (!safeFeatureSlugPattern.hasMatch(trimmed)) return null;
    return trimmed;
  }

  static int _requireInt(Object? value) {
    if (value is int) return value;
    throw const MenuUnexpectedFailure();
  }

  static int? _optionalInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    throw const MenuUnexpectedFailure();
  }
}
