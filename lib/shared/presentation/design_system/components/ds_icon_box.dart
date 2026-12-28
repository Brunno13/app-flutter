import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Semantic tone of [DsIconBox].
enum DsIconBoxTone { neutral, primary, error, success, info }

/// Visual size of [DsIconBox] (`sm: 36×36` for list/card leading icons,
/// `md: 48×48` for empty/error states, `hero: 64×64` for lock/status screens).
enum DsIconBoxSize { xs, sm, md, hero }

/// Shape of [DsIconBox].
enum DsIconBoxShape { rounded, circle }

/// Reusable tinted icon container consuming semantic tokens so list leading
/// icons, modal badges, and hero status icons share one consistent geometry.
class DsIconBox extends StatelessWidget {
  const DsIconBox({
    required this.icon,
    this.tone = DsIconBoxTone.neutral,
    this.size = DsIconBoxSize.sm,
    this.shape = DsIconBoxShape.rounded,
    this.muted = false,
    super.key,
  });

  const DsIconBox.hero({
    required this.icon,
    this.tone = DsIconBoxTone.primary,
    this.muted = false,
    super.key,
  }) : size = DsIconBoxSize.hero,
       shape = DsIconBoxShape.circle;

  final IconData icon;
  final DsIconBoxTone tone;
  final DsIconBoxSize size;
  final DsIconBoxShape shape;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final layout = context.dsLayout;

    final double boxDimension = switch (size) {
      DsIconBoxSize.xs => DsSizes.iconBoxXs,
      DsIconBoxSize.sm => DsSizes.iconBoxSm,
      DsIconBoxSize.md => DsSizes.iconHero,
      DsIconBoxSize.hero => DsSizes.iconBoxHero,
    };

    final double iconSize = switch (size) {
      DsIconBoxSize.xs => DsSizes.iconXs,
      DsIconBoxSize.sm => DsSizes.iconCompact,
      DsIconBoxSize.md => DsSizes.iconMd,
      DsIconBoxSize.hero => 28,
    };

    final Color background = switch (tone) {
      DsIconBoxTone.neutral => colors.surfaceSubtle,
      DsIconBoxTone.primary => colors.primaryContainer,
      DsIconBoxTone.error => colors.errorContainer,
      DsIconBoxTone.success => colors.successContainer,
      DsIconBoxTone.info => colors.infoContainer,
    };

    final Color foreground = muted
        ? colors.textSecondary
        : switch (tone) {
            DsIconBoxTone.neutral => colors.textPrimary,
            DsIconBoxTone.primary => colors.primary,
            DsIconBoxTone.error => colors.error,
            DsIconBoxTone.success => colors.success,
            DsIconBoxTone.info => colors.info,
          };

    final BorderRadius? radius = shape == DsIconBoxShape.circle
        ? null
        : (size == DsIconBoxSize.sm || size == DsIconBoxSize.xs)
        ? layout.controlBorderRadius
        : layout.containerBorderRadius;

    return Container(
      width: boxDimension,
      height: boxDimension,
      decoration: BoxDecoration(
        color: background,
        shape: shape == DsIconBoxShape.circle
            ? BoxShape.circle
            : BoxShape.rectangle,
        borderRadius: radius,
      ),
      child: Icon(icon, size: iconSize, color: foreground),
    );
  }
}
