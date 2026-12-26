import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Discreet mobile empty state (`48px` neutral icon container, clear title,
/// concise guidance, and optional actions slot) matching Doop's `EmptyState`.
class DsEmptyState extends StatelessWidget {
  const DsEmptyState({
    required this.title,
    required this.description,
    this.icon = Icons.inbox_outlined,
    this.actions,
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return Padding(
      padding: EdgeInsets.all(layout.insetLg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DsIconBox(
            icon: icon,
            tone: DsIconBoxTone.neutral,
            size: DsIconBoxSize.md,
            muted: true,
          ),
          SizedBox(height: layout.gapLg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: typography.titleLg.copyWith(color: colors.textPrimary),
          ),
          SizedBox(height: layout.gapSm),
          Text(
            description,
            textAlign: TextAlign.center,
            style: typography.bodySm.copyWith(color: colors.textSecondary),
          ),
          if (actions != null) ...[SizedBox(height: layout.gapXl), actions!],
        ],
      ),
    );
  }
}
