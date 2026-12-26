import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Compact inline action link in semantic `primary` tint with a WCAG-compliant
/// `44pt` minimum touch target (`DsLayoutTokens.touchTargetMin`).
class DsLink extends StatelessWidget {
  const DsLink({
    required this.label,
    required this.onTap,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final enabled = onTap != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DsRadius.xs),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: layout.touchTargetMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpacing.s1),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: typography.labelMd.copyWith(
                    color: enabled ? colors.primary : colors.textDisabled,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
