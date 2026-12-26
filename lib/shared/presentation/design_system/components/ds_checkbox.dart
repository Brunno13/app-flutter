import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Full-width mobile checkbox row (`48dp` minimum touch height, `20×20` box,
/// `4px` radius) matching Doop's `Checkbox` specification.
class DsCheckbox extends StatelessWidget {
  const DsCheckbox({
    required this.value,
    required this.label,
    required this.onChanged,
    this.description,
    this.tristate = false,
    this.hasError = false,
    super.key,
  });

  /// `true` checked, `false` unchecked, `null` indeterminate (when [tristate] is true).
  final bool? value;
  final String label;
  final String? description;
  final bool tristate;
  final bool hasError;
  final ValueChanged<bool?>? onChanged;

  void _handleTap() {
    final callback = onChanged;
    if (callback == null) return;
    if (tristate) {
      if (value == false) {
        callback(true);
      } else if (value == true) {
        callback(null);
      } else {
        callback(false);
      }
    } else {
      callback(!(value ?? false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isDisabled = onChanged == null;
    final bool isFilled = value == true || value == null;

    final Color boxFill = isDisabled
        ? colors.surfaceSubtle
        : isFilled
        ? colors.primary
        : colors.surface;

    final Color boxBorder = isDisabled
        ? colors.divider
        : hasError
        ? colors.error
        : isFilled
        ? colors.primary
        : colors.borderStrong;

    final Color iconColor = isDisabled ? colors.textDisabled : colors.onPrimary;
    final Color labelColor = isDisabled
        ? colors.textDisabled
        : colors.textPrimary;
    final Color descColor = isDisabled
        ? colors.textDisabled
        : hasError
        ? colors.error
        : colors.textSecondary;

    return Semantics(
      checked: value == true,
      mixed: value == null,
      enabled: !isDisabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : _handleTap,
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
                        color: boxFill,
                        borderRadius: BorderRadius.circular(DsRadius.xs),
                        border: Border.all(
                          color: boxBorder,
                          width: DsBorderWidth.control,
                        ),
                      ),
                      child: value == true
                          ? Icon(Icons.check, size: 14, color: iconColor)
                          : value == null
                          ? Icon(Icons.remove, size: 14, color: iconColor)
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
