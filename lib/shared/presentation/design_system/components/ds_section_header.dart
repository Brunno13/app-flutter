import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Standard section heading (`titleMd`) with optional supporting subtitle
/// (`bodySm`), used above grouped cards in settings, profile, and security
/// screens.
class DsSectionHeader extends StatelessWidget {
  const DsSectionHeader({required this.title, this.subtitle, super.key})
    : _isLabel = false;

  const DsSectionHeader.label({required this.title, super.key})
    : subtitle = null,
      _isLabel = true;

  final bool _isLabel;

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    if (_isLabel) {
      final style = typography.labelSm;
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: DsSpacing.half),
        child: Semantics(
          header: true,
          child: Text(
            title.toUpperCase(),
            style: style.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: (style.fontSize ?? 12) * 0.04,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: typography.titleMd.copyWith(color: colors.textPrimary),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          SizedBox(height: layout.gapXs),
          Text(
            subtitle!,
            style: typography.bodySm.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}
