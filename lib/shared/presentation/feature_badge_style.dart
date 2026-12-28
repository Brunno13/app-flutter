import 'package:app_flutter/shared/domain/features/feature_badge.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';

DsBadgeTone dsToneForFeatureBadge(FeatureBadgeTone? tone) => switch (tone) {
  FeatureBadgeTone.neutral => DsBadgeTone.neutral,
  FeatureBadgeTone.success => DsBadgeTone.success,
  FeatureBadgeTone.primary || null => DsBadgeTone.primary,
};
