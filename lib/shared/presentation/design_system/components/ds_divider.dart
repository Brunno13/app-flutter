import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Variant of [DsDivider] matching Doop's `Divider` component.
enum DsDividerVariant { full, inset, middle }

/// Hairline `1px` horizontal divider consuming `DsColorTokens.divider`,
/// supporting `full`, `inset` (`56px` default or custom), `middle`, and
/// optional centered [label].
class DsDivider extends StatelessWidget {
  const DsDivider({
    this.variant = DsDividerVariant.full,
    this.insetIndent = 56,
    this.label,
    super.key,
  });

  final DsDividerVariant variant;
  final double insetIndent;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    if (label != null && label!.isNotEmpty) {
      return Row(
        children: [
          Expanded(
            child: Divider(
              height: layout.borderDefault,
              thickness: layout.borderDefault,
              color: colors.divider,
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: layout.gapMd),
            child: Text(
              label!,
              style: typography.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          Expanded(
            child: Divider(
              height: layout.borderDefault,
              thickness: layout.borderDefault,
              color: colors.divider,
            ),
          ),
        ],
      );
    }

    final double indent = switch (variant) {
      DsDividerVariant.full => 0,
      DsDividerVariant.inset => insetIndent,
      DsDividerVariant.middle => DsSpacing.s4,
    };

    final double endIndent = variant == DsDividerVariant.middle
        ? DsSpacing.s4
        : 0;

    return Divider(
      height: layout.borderDefault,
      thickness: layout.borderDefault,
      indent: indent,
      endIndent: endIndent,
      color: colors.divider,
    );
  }
}
