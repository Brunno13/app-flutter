import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Structural variant of [DsSkeleton] matching Doop's `Skeleton` component.
enum DsSkeletonVariant { text, row, card, rect }

/// Geometry-preserving loading placeholder using `surfaceSubtle` and `divider`
/// tokens without harsh shimmer effects (static under OS Reduce Motion).
class DsSkeleton extends StatelessWidget {
  const DsSkeleton({
    this.variant = DsSkeletonVariant.row,
    this.width,
    this.height,
    this.borderRadius,
    this.useDividerColor = false,
    super.key,
  });

  final DsSkeletonVariant variant;
  final bool useDividerColor;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final layout = context.dsLayout;

    Widget bar({double? w, required double h, BorderRadius? radius}) =>
        Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: useDividerColor ? colors.divider : colors.surfaceSubtle,
            borderRadius: radius ?? BorderRadius.circular(DsRadius.xs),
          ),
        );

    return ExcludeSemantics(
      child: switch (variant) {
        DsSkeletonVariant.text => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            bar(w: width ?? double.infinity, h: 14),
            SizedBox(height: layout.gapSm),
            bar(w: (width ?? 220) * 0.72, h: 14),
          ],
        ),
        DsSkeletonVariant.row => Padding(
          padding: EdgeInsets.symmetric(vertical: layout.insetSm),
          child: Row(
            children: [
              bar(w: 40, h: 40, radius: BorderRadius.circular(DsRadius.full)),
              SizedBox(width: layout.gapMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(w: 160, h: 14),
                    SizedBox(height: layout.gapSm),
                    bar(w: 110, h: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        DsSkeletonVariant.card => DsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              bar(w: 140, h: 16),
              SizedBox(height: layout.gapMd),
              bar(w: double.infinity, h: 12),
              SizedBox(height: layout.gapSm),
              bar(w: 200, h: 12),
            ],
          ),
        ),
        DsSkeletonVariant.rect => bar(
          w: width ?? double.infinity,
          h: height ?? 48,
          radius: borderRadius ?? layout.controlBorderRadius,
        ),
      },
    );
  }
}
