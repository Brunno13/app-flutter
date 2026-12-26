import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual variant of [DsTabs] matching Doop's `Tabs` component.
enum DsTabsVariant { underline, segmented }

/// Tab item descriptor for [DsTabs].
@immutable
class DsTabItem<T> {
  const DsTabItem({required this.value, required this.label});

  final T value;
  final String label;
}

/// In-screen horizontal Tabs supporting discreet `underline` (`2px primary`
/// over hairline `divider`) and flat `segmented` (`surfaceSubtle` track +
/// `surface` active segment) styles with `44pt+` touch targets.
class DsTabs<T> extends StatelessWidget {
  const DsTabs({
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.variant = DsTabsVariant.underline,
    super.key,
  });

  final List<DsTabItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final DsTabsVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    if (variant == DsTabsVariant.segmented) {
      return Container(
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: layout.controlBorderRadius,
        ),
        padding: const EdgeInsets.all(3),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final labelStyle = typography.labelMd;
            final available =
                (constraints.maxWidth - 6) / (items.isEmpty ? 1 : items.length);
            final fits = items.every((item) {
              final painter = TextPainter(
                text: TextSpan(text: item.label, style: labelStyle),
                textScaler: MediaQuery.textScalerOf(context),
                textDirection: Directionality.of(context),
              )..layout();
              final w = painter.width;
              painter.dispose();
              return w + DsSpacing.s4 <= available;
            });

            Widget buildSegment(DsTabItem<T> item) {
              final selected = item.value == selectedValue;
              return Semantics(
                button: true,
                selected: selected,
                inMutuallyExclusiveGroup: true,
                label: item.label,
                child: Material(
                  color: selected ? colors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(DsRadius.sm - 2),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(item.value),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: layout.touchTargetMin,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: DsSpacing.s3,
                          vertical: DsSpacing.s2,
                        ),
                        child: Center(
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            style: typography.labelMd.copyWith(
                              color: selected
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            if (!fits) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpacing.s1,
                children: items.map(buildSegment).toList(),
              );
            }

            return Row(
              children: [
                for (final item in items) Expanded(child: buildSegment(item)),
              ],
            );
          },
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.divider,
            width: layout.borderDefault,
          ),
        ),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _UnderlineTab<T>(
                item: item,
                selected: item.value == selectedValue,
                colors: colors,
                typography: typography,
                layout: layout,
                onTap: () => onChanged(item.value),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnderlineTab<T> extends StatelessWidget {
  const _UnderlineTab({
    required this.item,
    required this.selected,
    required this.colors,
    required this.typography,
    required this.layout,
    required this.onTap,
  });

  final DsTabItem<T> item;
  final bool selected;
  final DsColorTokens colors;
  final DsTypographyTokens typography;
  final DsLayoutTokens layout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: layout.touchTargetMin),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? colors.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.s3,
            vertical: DsSpacing.s2,
          ),
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.labelMd.copyWith(
              color: selected ? colors.primary : colors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
