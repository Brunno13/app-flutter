import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Action item descriptor for [DsMenu].
@immutable
class DsMenuItem<T> {
  const DsMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.selected = false,
    this.destructive = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool selected;
  final bool destructive;
}

/// Compact contextual menu (`minWidth: 216`, `12px` radius, `surfaceRaised`,
/// `44pt` item height, separated destructive actions) matching Doop's `Menu`.
class DsMenu<T> extends StatelessWidget {
  const DsMenu({required this.items, required this.onSelected, super.key});

  final List<DsMenuItem<T>> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final regular = items.where((i) => !i.destructive).toList();
    final destructive = items.where((i) => i.destructive).toList();

    Widget buildRow(DsMenuItem<T> item) {
      final fg = item.destructive ? colors.error : colors.textPrimary;
      return Semantics(
        button: true,
        selected: item.selected,
        label: item.label,
        child: InkWell(
          onTap: () => onSelected(item.value),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: layout.touchTargetMin),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: layout.insetLg,
                vertical: layout.insetSm,
              ),
              child: Row(
                children: [
                  if (item.icon != null) ...[
                    Icon(item.icon, size: DsSizes.iconCompact, color: fg),
                    SizedBox(width: layout.gapMd),
                  ],
                  Expanded(
                    child: Text(
                      item.label,
                      style: typography.bodySm.copyWith(
                        color: fg,
                        fontWeight: item.selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (item.selected) ...[
                    SizedBox(width: layout.gapSm),
                    Icon(
                      Icons.check,
                      size: DsSizes.iconXs,
                      color: colors.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 216),
      child: Material(
        color: colors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: layout.containerBorderRadius,
          side: BorderSide(color: colors.divider, width: layout.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DsSpacing.s1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in regular) buildRow(item),
              if (regular.isNotEmpty && destructive.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: DsSpacing.s1),
                  child: DsDivider(),
                ),
              ],
              for (final item in destructive) buildRow(item),
            ],
          ),
        ),
      ),
    );
  }
}
