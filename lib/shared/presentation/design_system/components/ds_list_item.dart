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
  }) : _navigation = false,
       badge = null;

  const DsListItem.navigation({
    required this.title,
    this.subtitle,
    this.leading,
    this.badge,
    required this.onTap,
    super.key,
  }) : _navigation = true,
       selected = false,
       enabled = true,
       padding = null,
       trailing = null;

  final bool _navigation;
  final Widget? badge;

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

    final badge = this.badge;
    final tail = _navigation
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badge != null) ...[badge, SizedBox(width: layout.gapSm)],
              Icon(
                Icons.chevron_right_rounded,
                size: DsSizes.iconXs,
                color: colors.textSecondary,
              ),
            ],
          )
        : trailing;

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
                    style:
                        (_navigation ? typography.bodyMd : typography.titleSm)
                            .copyWith(
                              color: titleColor,
                              fontWeight: _navigation ? FontWeight.w500 : null,
                            ),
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
            if (tail != null) ...[SizedBox(width: layout.gapMd), tail],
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
