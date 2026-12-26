import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Variant of [DsChip] matching Doop's `Chip` component.
enum DsChipVariant { filter, assist, input }

/// Compact interactive chip (`8px` radius, `34px` visual height, expanded
/// `44pt+` hit area) for filters, lightweight actions, and removable tags.
class DsChip extends StatelessWidget {
  const DsChip({
    required this.label,
    this.variant = DsChipVariant.filter,
    this.selected = false,
    this.enabled = true,
    this.leadingIcon,
    this.onTap,
    this.onRemove,
    this.removeTooltip,
    super.key,
  });

  final String label;
  final DsChipVariant variant;
  final bool selected;
  final bool enabled;
  final IconData? leadingIcon;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final String? removeTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final Color bg = !enabled
        ? colors.surfaceSubtle
        : selected
        ? colors.selected
        : colors.surface;

    final Color fg = !enabled
        ? colors.textDisabled
        : selected
        ? colors.onSelected
        : colors.textPrimary;

    final Color borderColor = !enabled
        ? colors.divider
        : selected
        ? colors.primary
        : colors.border;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: layout.touchTargetMin),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: layout.controlBorderRadius,
              side: BorderSide(color: borderColor, width: layout.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 34),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.s3,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected && variant == DsChipVariant.filter) ...[
                        Icon(Icons.check, size: DsSizes.iconXs, color: fg),
                        const SizedBox(width: DsSpacing.s1 + DsSpacing.half),
                      ] else if (leadingIcon != null) ...[
                        Icon(leadingIcon, size: DsSizes.iconXs, color: fg),
                        const SizedBox(width: DsSpacing.s1 + DsSpacing.half),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.labelMd.copyWith(color: fg),
                        ),
                      ),
                      if (variant == DsChipVariant.input &&
                          onRemove != null) ...[
                        const SizedBox(width: DsSpacing.s1 + DsSpacing.half),
                        Semantics(
                          container: true,
                          button: true,
                          label: removeTooltip ?? 'Remove $label',
                          child: InkWell(
                            onTap: enabled ? onRemove : null,
                            customBorder: const CircleBorder(),
                            child: Icon(
                              Icons.close,
                              size: DsSizes.iconXs,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ],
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
