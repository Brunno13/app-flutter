import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Full-width mobile radio button row (`48dp` minimum touch height, `20×20`
/// circle, `10px` center dot) matching Doop's `RadioButton` specification.
class DsRadioButton<T> extends StatelessWidget {
  const DsRadioButton({
    required this.value,
    required this.groupValue,
    required this.label,
    required this.onChanged,
    this.description,
    this.hasError = false,
    super.key,
  });

  final T value;
  final T? groupValue;
  final String label;
  final String? description;
  final bool hasError;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isDisabled = onChanged == null;
    final bool isSelected = value == groupValue;

    final Color ringFill = isDisabled ? colors.surfaceSubtle : colors.surface;
    final Color ringBorder = isDisabled
        ? colors.divider
        : hasError
        ? colors.error
        : isSelected
        ? colors.primary
        : colors.borderStrong;

    final Color dotColor = isDisabled ? colors.textDisabled : colors.primary;
    final Color labelColor = isDisabled
        ? colors.textDisabled
        : colors.textPrimary;
    final Color descColor = isDisabled
        ? colors.textDisabled
        : hasError
        ? colors.error
        : colors.textSecondary;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      enabled: !isDisabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : () => onChanged?.call(value),
          borderRadius: layout.controlBorderRadius,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: layout.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: DsSpacing.s1,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: DsSpacing.half),
                    child: AnimatedContainer(
                      duration: DsMotion.resolve(context, DsMotion.fast),
                      width: DsSizes.iconSm,
                      height: DsSizes.iconSm,
                      decoration: BoxDecoration(
                        color: ringFill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: ringBorder,
                          width: DsBorderWidth.control,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                  SizedBox(width: layout.gapMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: typography.bodyMd.copyWith(color: labelColor),
                        ),
                        if (description != null && description!.isNotEmpty) ...[
                          const SizedBox(height: DsSpacing.half),
                          Text(
                            description!,
                            style: typography.bodySm.copyWith(color: descColor),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
