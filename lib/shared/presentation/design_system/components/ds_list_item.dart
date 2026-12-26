import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Mobile list row (`minHeight: 56`) matching Doop's `ListItem` component.
class DsListItem extends StatelessWidget {
  const DsListItem({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    this.padding,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final Color bgColor = selected ? colors.selected : Colors.transparent;
    final Color titleColor = !enabled
        ? colors.textDisabled
        : selected
        ? colors.onSelected
        : colors.textPrimary;
    final Color subtitleColor = !enabled
        ? colors.textDisabled
        : selected
        ? colors.onSelected
        : colors.textSecondary;

    final Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding:
            padding ??
            EdgeInsets.symmetric(
              horizontal: layout.insetLg,
              vertical: layout.insetMd,
            ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, SizedBox(width: layout.gapMd)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: typography.titleSm.copyWith(color: titleColor),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: DsSpacing.half),
                    Text(
                      subtitle!,
                      style: typography.bodySm.copyWith(color: subtitleColor),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: layout.gapMd), trailing!],
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      enabled: enabled,
      selected: selected,
      child: Material(
        color: bgColor,
        child: InkWell(onTap: enabled ? onTap : null, child: row),
      ),
    );
  }
}
