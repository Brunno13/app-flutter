import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Recoverable mobile error state (`48px` subtle error icon badge, clear
/// message, optional diagnostic code, and actions slot) matching Doop's
/// `ErrorState`.
class DsErrorState extends StatelessWidget {
  const DsErrorState({
    required this.title,
    required this.description,
    this.icon = Icons.cancel_outlined,
    this.code,
    this.actions,
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;
  final String? code;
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
            tone: DsIconBoxTone.error,
            size: DsIconBoxSize.md,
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
          if (code != null && code!.isNotEmpty) ...[
            SizedBox(height: layout.gapMd),
            DsBadge(label: code!, tone: DsBadgeTone.error),
          ],
          if (actions != null) ...[SizedBox(height: layout.gapXl), actions!],
        ],
      ),
    );
  }
}
