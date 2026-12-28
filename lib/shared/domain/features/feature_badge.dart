/// Badge tone vocabulary shared by the API Quarkus `v1.8.0` dynamic Menu and
/// Home Widget contracts (AQK-28).
enum FeatureBadgeTone { primary, success, neutral }

/// Strictly parses a nullable badge tone string returned by the server.
///
/// Unknown values fail safely to `null` (callers default to
/// [FeatureBadgeTone.primary] when `badgeCount != null`).
FeatureBadgeTone? parseFeatureBadgeTone(Object? raw) {
  if (raw == null) return null;
  if (raw is! String) return null;
  if (raw == 'primary') return FeatureBadgeTone.primary;
  if (raw == 'success') return FeatureBadgeTone.success;
  if (raw == 'neutral') return FeatureBadgeTone.neutral;
  return null;
}

/// Validates safe API feature/icon slugs matching `^[a-z0-9][a-z0-9_-]{0,63}$`.
final RegExp safeFeatureSlugPattern = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');
