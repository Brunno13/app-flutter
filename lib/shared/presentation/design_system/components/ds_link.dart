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
  }) : _compact = false,
       leading = null,
       trailing = null,
       foreground = null;

  const DsLink.compact({
    required this.label,
    required this.onTap,
    this.leading,
    this.trailing,
    this.foreground,
    this.semanticLabel,
    super.key,
  }) : _compact = true;

  final bool _compact;
  final Widget? leading;
  final Widget? trailing;
  final Color? foreground;

  final String label;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final enabled = onTap != null;

    final text = Text(
      label,
      style: (_compact ? typography.labelSm : typography.labelMd).copyWith(
        color: foreground ?? (enabled ? colors.primary : colors.textDisabled),
        fontWeight: FontWeight.w500,
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DsRadius.xs),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: layout.touchTargetMin,
              minWidth: _compact ? layout.touchTargetMin : 0,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: _compact ? DsSpacing.half : DsSpacing.s1,
              ),
              child: Center(
                widthFactor: 1,
                child: _compact
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: DsSpacing.half),
                          ],
                          Flexible(child: text),
                          if (trailing != null) ...[
                            const SizedBox(width: DsSpacing.half),
                            trailing!,
                          ],
                        ],
                      )
                    : text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
