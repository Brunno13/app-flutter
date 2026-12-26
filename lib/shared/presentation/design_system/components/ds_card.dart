import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual variant of [DsCard] matching Doop's `Card` component.
enum DsCardVariant { outlined, filled, elevated }

/// Discreet mobile content container (`12px` radius) with `outlined`, `filled`,
/// and `elevated` variants and optional header (`eyebrow`, `title`, `badge`,
/// `subtitle`).
class DsCard extends StatelessWidget {
  const DsCard({
    this.variant = DsCardVariant.outlined,
    this.eyebrow,
    this.title,
    this.subtitle,
    this.badge,
    this.child,
    this.padding,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    super.key,
  });

  final DsCardVariant variant;
  final String? eyebrow;
  final String? title;
  final String? subtitle;
  final Widget? badge;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color background = switch (variant) {
      DsCardVariant.outlined => colors.surface,
      DsCardVariant.filled => colors.surfaceSubtle,
      DsCardVariant.elevated => colors.surfaceRaised,
    };

    final BorderSide side = selected
        ? BorderSide(color: colors.primary, width: layout.borderDefault)
        : variant == DsCardVariant.outlined ||
              (variant == DsCardVariant.elevated && !isDark)
        ? BorderSide(color: colors.divider, width: layout.borderDefault)
        : BorderSide.none;

    final List<BoxShadow> shadows = variant == DsCardVariant.elevated && !isDark
        ? [
            BoxShadow(
              color: colors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ]
        : const [];

    final bool hasHeader =
        eyebrow != null || title != null || subtitle != null || badge != null;

    final Widget? cardChild = child;
    final Widget body = Padding(
      padding: padding ?? EdgeInsets.all(layout.insetLg),
      child: !hasHeader && cardChild != null
          ? cardChild
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHeader) ...[
                  if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                    Text(
                      eyebrow!,
                      style: typography.labelSm.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    SizedBox(height: layout.gapXs),
                  ],
                  if (title != null || badge != null)
                    Row(
                      children: [
                        if (title != null)
                          Expanded(
                            child: Text(
                              title!,
                              style: typography.titleMd.copyWith(
                                color: enabled
                                    ? colors.textPrimary
                                    : colors.textDisabled,
                              ),
                            ),
                          ),
                        if (badge != null) ...[
                          SizedBox(width: layout.gapSm),
                          badge!,
                        ],
                      ],
                    ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    SizedBox(height: layout.gapXs),
                    Text(
                      subtitle!,
                      style: typography.bodySm.copyWith(
                        color: enabled
                            ? colors.textSecondary
                            : colors.textDisabled,
                      ),
                    ),
                  ],
                  if (cardChild != null) ...[
                    SizedBox(height: layout.gapMd),
                    cardChild,
                  ],
                ],
              ],
            ),
    );

    final Widget container = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: layout.containerBorderRadius,
        border: Border.fromBorderSide(side),
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: layout.containerBorderRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null && enabled
            ? InkWell(onTap: onTap, child: body)
            : body,
      ),
    );

    if (!enabled) {
      return Opacity(opacity: DsOpacity.disabled, child: container);
    }
    return container;
  }
}
