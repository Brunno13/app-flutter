import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Flat, discreet `44×24` toggle switch matching Doop's `Switch` track/thumb
/// geometry (`1.25px` `borderStrong` in `off`, `primary` in `on`, `18px` thumb).
class DsSwitchToggle extends StatelessWidget {
  const DsSwitchToggle({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = onChanged == null;
    return Semantics(
      toggled: value,
      enabled: !isDisabled,
      label: semanticLabel,
      child: GestureDetector(
        onTap: isDisabled ? null : () => onChanged?.call(!value),
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: DsSizes.touchTarget,
            minHeight: DsSizes.touchTargetMin,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: _SwitchTrack(value: value, isDisabled: isDisabled),
          ),
        ),
      ),
    );
  }
}

/// Full-width switch setting row (`48dp` minimum touch height) matching Doop's
/// `Switch` component.
class DsSwitch extends StatelessWidget {
  const DsSwitch({
    required this.value,
    required this.label,
    required this.onChanged,
    this.description,
    this.leading,
    this.padding = const EdgeInsets.symmetric(vertical: 10),
    super.key,
  });

  final bool value;
  final String label;
  final String? description;
  final Widget? leading;
  final EdgeInsetsGeometry padding;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isDisabled = onChanged == null;
    final Color labelColor = isDisabled
        ? colors.textDisabled
        : colors.textPrimary;
    final Color descColor = isDisabled
        ? colors.textDisabled
        : colors.textSecondary;

    return Semantics(
      toggled: value,
      enabled: !isDisabled,
      label: label,
      hint: description,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : () => onChanged?.call(!value),
          borderRadius: layout.controlBorderRadius,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: layout.touchTarget),
            child: Padding(
              padding: padding,
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      SizedBox(width: layout.gapMd),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: typography.bodyMd.copyWith(
                              color: labelColor,
                            ),
                          ),
                          if (description != null &&
                              description!.isNotEmpty) ...[
                            const SizedBox(height: DsSpacing.half),
                            Text(
                              description!,
                              style: typography.bodySm.copyWith(
                                color: descColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: layout.gapMd),
                    SizedBox(
                      width: layout.touchTarget,
                      height: layout.touchTargetMin,
                      child: Center(
                        child: _SwitchTrack(
                          value: value,
                          isDisabled: isDisabled,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTrack extends StatelessWidget {
  const _SwitchTrack({required this.value, required this.isDisabled});

  final bool value;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;

    final Color trackColor = isDisabled
        ? colors.disabled
        : value
        ? colors.primary
        : colors.surfaceSubtle;

    final Color borderColor = isDisabled
        ? colors.divider
        : value
        ? colors.primary
        : colors.borderStrong;

    final Color thumbColor = isDisabled
        ? colors.textDisabled
        : value
        ? colors.onPrimary
        : colors.textSecondary;

    final duration = DsMotion.resolve(context, DsMotion.fast);

    return AnimatedContainer(
      duration: duration,
      curve: DsMotion.standard,
      width: 44,
      height: 24,
      padding: const EdgeInsets.all(DsSpacing.half),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(DsRadius.full),
        border: Border.all(color: borderColor, width: DsBorderWidth.control),
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: DsMotion.standard,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: DsSizes.iconCompact,
          height: DsSizes.iconCompact,
          decoration: BoxDecoration(color: thumbColor, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
