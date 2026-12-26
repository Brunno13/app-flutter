import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Option model for [DsSelect].
@immutable
class DsSelectOption<T> {
  const DsSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// Smartphone-first select field following Doop's `Select` specification.
///
/// Opens a modal bottom sheet to choose among [options], using semantic tokens
/// for resting, active/open, error, and disabled states.
class DsSelect<T> extends StatefulWidget {
  const DsSelect({
    required this.options,
    required this.onChanged,
    this.value,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.sheetTitle,
    this.enabled = true,
    super.key,
  });

  final List<DsSelectOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final String? sheetTitle;
  final bool enabled;

  @override
  State<DsSelect<T>> createState() => _DsSelectState<T>();
}

class _DsSelectState<T> extends State<DsSelect<T>> {
  bool _isOpen = false;

  DsSelectOption<T>? get _selectedOption {
    for (final option in widget.options) {
      if (option.value == widget.value) return option;
    }
    return null;
  }

  Future<void> _openSheet() async {
    if (!widget.enabled || widget.onChanged == null) return;
    setState(() => _isOpen = true);
    final selected = await showDsBottomSheet<T>(
      context,
      title: widget.sheetTitle ?? widget.label,
      showClose: false,
      content: Builder(
        builder: (sheetContext) {
          final colors = sheetContext.dsColors;
          final typography = sheetContext.dsTypography;
          final layout = sheetContext.dsLayout;
          return ListView.separated(
            shrinkWrap: true,
            itemCount: widget.options.length,
            separatorBuilder: (_, _) => const DsDivider(),
            itemBuilder: (_, index) {
              final option = widget.options[index];
              final isSelected = option.value == widget.value;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(option.value),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: layout.touchTarget),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: layout.insetMd,
                        horizontal: layout.insetSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.label,
                                  style: typography.bodyMd.copyWith(
                                    color: isSelected
                                        ? colors.primary
                                        : colors.textPrimary,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                if (option.subtitle != null)
                                  Text(
                                    option.subtitle!,
                                    style: typography.caption,
                                  ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check,
                              size: DsSizes.iconSm,
                              color: colors.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
    if (mounted) {
      setState(() => _isOpen = false);
      if (selected != null) widget.onChanged?.call(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool isDisabled = !widget.enabled || widget.onChanged == null;
    final bool hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final selected = _selectedOption;

    final Color labelColor = isDisabled
        ? colors.textDisabled
        : _isOpen
        ? colors.textPrimary
        : colors.textSecondary;

    final Color fillColor = isDisabled ? colors.surfaceSubtle : colors.surface;
    final Color borderColor = isDisabled
        ? colors.divider
        : hasError
        ? colors.error
        : _isOpen
        ? colors.focusRing
        : colors.border;

    final Color textColor = isDisabled
        ? colors.textDisabled
        : selected != null
        ? colors.textPrimary
        : colors.textSecondary;

    final Color chevronColor = isDisabled
        ? colors.textDisabled
        : _isOpen
        ? colors.textPrimary
        : colors.textSecondary;

    final String? footerMessage = hasError
        ? widget.errorText
        : widget.helperText;
    final Color footerColor = isDisabled
        ? colors.textDisabled
        : hasError
        ? colors.error
        : colors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          Text(
            widget.label!,
            style: typography.labelMd.copyWith(color: labelColor),
          ),
          const SizedBox(height: DsSpacing.s1 + DsSpacing.half),
        ],
        Semantics(
          button: true,
          enabled: !isDisabled,
          label: widget.label,
          value: selected?.label ?? widget.placeholder,
          child: Material(
            color: fillColor,
            shape: RoundedRectangleBorder(
              borderRadius: layout.controlBorderRadius,
              side: BorderSide(color: borderColor, width: layout.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isDisabled ? null : _openSheet,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: layout.controlMd),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: layout.insetLg,
                    vertical: layout.insetSm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selected?.label ?? widget.placeholder ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.bodyMd.copyWith(color: textColor),
                        ),
                      ),
                      SizedBox(width: layout.gapMd),
                      AnimatedRotation(
                        turns: _isOpen ? 0.5 : 0.0,
                        duration: DsMotion.resolve(context, DsMotion.fast),
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          size: DsSizes.iconSm,
                          color: chevronColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (footerMessage != null && footerMessage.isNotEmpty) ...[
          const SizedBox(height: DsSpacing.s1 + DsSpacing.half),
          DsFieldHelperRow(
            message: footerMessage,
            color: footerColor,
            showErrorIcon: hasError,
          ),
        ],
      ],
    );
  }
}
