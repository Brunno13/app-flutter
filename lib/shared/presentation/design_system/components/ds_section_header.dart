import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Standard section heading (`titleMd`) with optional supporting subtitle
/// (`bodySm`), used above grouped cards in settings, profile, and security
/// screens.
class DsSectionHeader extends StatelessWidget {
  const DsSectionHeader({required this.title, this.subtitle, super.key});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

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
