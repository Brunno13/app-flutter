import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Size of [DsLoadingIndicator] (`sm: 16`, `md: 24`, `lg: 36`).
enum DsLoadingSize { sm, md, lg }

/// Semantic tone of [DsLoadingIndicator].
enum DsLoadingTone { primary, neutral, inverse }

/// Indeterminate circular loading indicator (`2px` stroke) with optional inline
/// or stacked status label matching Doop's `LoadingIndicator` component.
class DsLoadingIndicator extends StatelessWidget {
  const DsLoadingIndicator({
    this.size = DsLoadingSize.md,
    this.tone = DsLoadingTone.primary,
    this.stacked = false,
    this.label,
    super.key,
  });

  final DsLoadingSize size;
  final DsLoadingTone tone;
  final bool stacked;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final double diameter = switch (size) {
      DsLoadingSize.sm => 16,
      DsLoadingSize.md => 24,
      DsLoadingSize.lg => 36,
    };

    final Color color = switch (tone) {
      DsLoadingTone.primary => colors.primary,
      DsLoadingTone.neutral => colors.textSecondary,
      DsLoadingTone.inverse => colors.textInverse,
    };

    final Widget spinner = SizedBox(
      width: diameter,
      height: diameter,
      child: CircularProgressIndicator(strokeWidth: 2, color: color),
    );

    if (label == null || label!.isEmpty) return spinner;

    final Widget text = Text(
      label!,
      style: typography.bodySm.copyWith(
        color: tone == DsLoadingTone.inverse
            ? colors.textInverse
            : colors.textSecondary,
      ),
    );

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          spinner,
          SizedBox(height: layout.gapMd),
          text,
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        spinner,
        SizedBox(width: layout.gapSm),
        Flexible(child: text),
      ],
    );
  }
}
