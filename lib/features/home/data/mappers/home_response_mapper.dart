import 'dart:convert';

import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/domain/network/iso_utc_parser.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';

/// Strictly parses `GET /app/home` and `GET /app/home/{featureId}` JSON
/// responses (API Quarkus `v1.8.0`), preserving exact server ordering.
abstract final class HomeResponseMapper {
  static HomeFeed parseFeed(String rawBody) {
    final decoded = _decodeMap(rawBody);
    final generatedAt = parseIsoUtcInstant(decoded['generatedAt']);
    final rawWidgets = decoded['widgets'];
    if (generatedAt == null || rawWidgets is! List<Object?>) {
      throw const HomeUnexpectedFailure();
    }

    final widgets = <HomeWidget>[];
    for (final entry in rawWidgets) {
      widgets.add(_parseWidgetMap(entry));
    }

    return HomeFeed(
      generatedAt: generatedAt,
      widgets: List<HomeWidget>.unmodifiable(widgets),
    );
  }

  static HomeWidget parseWidget(String rawBody) =>
      _parseWidgetMap(_decodeMap(rawBody));

  /// Encodes a validated [HomeFeed] back into the canonical API JSON envelope
  /// so isolated single-widget updates can be persisted cleanly in ObjectBox.
  static String encodeFeed(HomeFeed feed) => jsonEncode({
    'generatedAt': feed.generatedAt.toUtc().toIso8601String(),
    'widgets': [
      for (final widget in feed.widgets)
        <String, Object?>{
          'featureId': widget.featureId,
          'title': widget.title,
          if (widget.icon.isNotEmpty) 'icon': widget.icon,
          if (widget.actionLabel != null) 'actionLabel': widget.actionLabel,
          'order': widget.order,
          if (widget.minAppVersion != null)
            'minAppVersion': widget.minAppVersion.toString(),
          'status': widget.status == HomeWidgetStatus.ok ? 'OK' : 'UNAVAILABLE',
          if (widget.schemaVersion != null)
            'schemaVersion': widget.schemaVersion,
          if (widget.badgeCount != null) 'badgeCount': widget.badgeCount,
          if (widget.badgeTone != null) 'badgeTone': widget.badgeTone!.name,
          if (widget.updatedAt != null)
            'updatedAt': widget.updatedAt!.toUtc().toIso8601String(),
          'summary': _displaySummary(widget),
        },
    ],
  });

  /// Only reviewed display fields may be persisted. Unknown versions keep
  /// their card metadata and use the presentation fallback.
  static Map<String, Object?>? _displaySummary(HomeWidget widget) {
    final data = widget.summary;
    if (data == null ||
        widget.schemaVersion != 1 ||
        widget.status != HomeWidgetStatus.ok) {
      return null;
    }
    final fields = <String, Object?>{};
    switch (widget.featureId) {
      case 'tasks':
        final count = data['todayCount'];
        if (count is int && count >= 0) fields['todayCount'] = count;
        final title = data['nextTitle'];
        if (title is String && title.length <= 256) fields['nextTitle'] = title;
      case 'reports':
        final total = data['total'];
        if (total is int && total >= 0) fields['total'] = total;
    }
    return fields.isEmpty ? null : fields;
  }

  static Map<Object?, Object?> _decodeMap(String rawBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw const HomeUnexpectedFailure();
    }
    if (decoded is! Map<Object?, Object?>) {
      throw const HomeUnexpectedFailure();
    }
    return decoded;
  }

  static HomeWidget _parseWidgetMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) throw const HomeUnexpectedFailure();
    final featureId = _requireSafeSlug(raw['featureId']);
    final title = _requireNonEmptyString(raw['title']);
    final icon = _optionalSafeSlug(raw['icon']) ?? '';
    final actionLabel = _optionalTrimmedString(raw['actionLabel']);
    final order = _requireInt(raw['order']);
    final rawMinVersion = raw['minAppVersion'];
    final minAppVersion = rawMinVersion is String
        ? AppVersion.tryParse(rawMinVersion)
        : null;
    if (rawMinVersion != null && minAppVersion == null) {
      throw const HomeUnexpectedFailure();
    }
    final status = _parseStatus(raw['status']);
    final schemaVersion = _optionalInt(raw['schemaVersion']);
    final badgeCount = _optionalInt(raw['badgeCount']);
    final parsedTone = parseFeatureBadgeTone(raw['badgeTone']);
    final badgeTone = badgeCount == null
        ? null
        : (parsedTone ?? FeatureBadgeTone.primary);
    final rawUpdatedAt = raw['updatedAt'];
    final updatedAt = rawUpdatedAt == null
        ? null
        : parseIsoUtcInstant(rawUpdatedAt);
    if (rawUpdatedAt != null && updatedAt == null) {
      throw const HomeUnexpectedFailure();
    }
    final summary = _optionalJsonObject(raw['summary']);
    if (summary != null && (schemaVersion == null || schemaVersion < 1)) {
      throw const HomeUnexpectedFailure();
    }

    return HomeWidget(
      featureId: featureId,
      title: title,
      icon: icon,
      actionLabel: actionLabel,
      order: order,
      minAppVersion: minAppVersion,
      status: status,
      schemaVersion: schemaVersion,
      badgeCount: badgeCount,
      badgeTone: badgeTone,
      updatedAt: updatedAt,
      summary: summary,
    );
  }

  static HomeWidgetStatus _parseStatus(Object? raw) {
    if (raw == 'OK') return HomeWidgetStatus.ok;
    if (raw == 'UNAVAILABLE') return HomeWidgetStatus.unavailable;
    throw const HomeUnexpectedFailure();
  }

  static Map<String, Object?>? _optionalJsonObject(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map<Object?, Object?>) throw const HomeUnexpectedFailure();
    final map = <String, Object?>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      if (key is! String) throw const HomeUnexpectedFailure();
      map[key] = entry.value;
    }
    return Map<String, Object?>.unmodifiable(map);
  }

  static String _requireNonEmptyString(Object? value) {
    if (value is! String) throw const HomeUnexpectedFailure();
    final trimmed = value.trim();
    if (trimmed.isEmpty) throw const HomeUnexpectedFailure();
    return trimmed;
  }

  static String? _optionalTrimmedString(Object? value) {
    if (value == null) return null;
    if (value is! String) throw const HomeUnexpectedFailure();
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _requireSafeSlug(Object? value) {
    if (value is! String) throw const HomeUnexpectedFailure();
    final trimmed = value.trim();
    if (!safeFeatureSlugPattern.hasMatch(trimmed)) {
      throw const HomeUnexpectedFailure();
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
    throw const HomeUnexpectedFailure();
  }

  static int? _optionalInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    throw const HomeUnexpectedFailure();
  }
}
