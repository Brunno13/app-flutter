import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Vertical size of [DsTextInput] (`md: 48`, `lg: 56`).
enum DsInputSize { md, lg }

/// Semantic tone for helper messages under input fields.
enum DsFieldHelperTone { neutral, success, error }

/// Single-line text input following Doop's `TextInput` specification:
/// persistent external label, crisp `8px` radius, `1px` border transitioning
/// to `focusRing` or `error`, optional leading icon and clear action, and
/// accessible non-color error indicator.
class DsTextInput extends StatefulWidget {
  const DsTextInput({
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.helperTone = DsFieldHelperTone.neutral,
    this.size = DsInputSize.md,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.enableSuggestions = true,
    this.autocorrect = true,
    this.showClear = false,
    this.clearTooltip,
    this.leadingIcon,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.maxLength,
    this.counterRevealThreshold,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    super.key,
  });

  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final DsFieldHelperTone helperTone;
  final DsInputSize size;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool enableSuggestions;
  final bool autocorrect;
  final bool showClear;
  final String? clearTooltip;
  final IconData? leadingIcon;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final int? counterRevealThreshold;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  State<DsTextInput> createState() => _DsTextInputState();
}

class _DsTextInputState extends State<DsTextInput> {
  FocusNode? _ownedFocusNode;
  TextEditingController? _ownedController;

  FocusNode get _focusNode => widget.focusNode ?? _ownedFocusNode!;
  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  bool get _hasFocus => _focusNode.hasFocus;
  bool get _hasText => _controller.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) _ownedFocusNode = FocusNode();
    if (widget.controller == null) _ownedController = TextEditingController();
    _focusNode.addListener(_handleStateChange);
    _controller.addListener(_handleStateChange);
  }

  @override
  void didUpdateWidget(covariant DsTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleStateChange,
      );
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _focusNode.addListener(_handleStateChange);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _handleStateChange,
      );
      if (widget.controller == null && _ownedController == null) {
        _ownedController = TextEditingController();
      }
      _controller.addListener(_handleStateChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleStateChange);
    _controller.removeListener(_handleStateChange);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _handleStateChange() {
    if (mounted) setState(() {});
  }

  void _handleClear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final bool isDisabled = !widget.enabled;
    final double minHeight = widget.size == DsInputSize.lg
        ? layout.controlLg
        : layout.controlMd;
    final double verticalPadding = widget.size == DsInputSize.lg
        ? layout.insetMd
        : layout.insetSm;

    final Color labelColor = isDisabled
        ? colors.textDisabled
        : _hasFocus
        ? colors.textPrimary
        : colors.textSecondary;

    final Color fillColor = isDisabled ? colors.surfaceSubtle : colors.surface;

    final Color borderColor = isDisabled
        ? colors.divider
        : hasError
        ? colors.error
        : _hasFocus
        ? colors.focusRing
        : colors.border;

    final Color iconColor = isDisabled
        ? colors.textDisabled
        : colors.textSecondary;

    final String? footerMessage = hasError
        ? widget.errorText
        : widget.helperText;
    final DsFieldHelperTone effectiveTone = hasError
        ? DsFieldHelperTone.error
        : widget.helperTone;
    final Color footerColor = isDisabled
        ? colors.textDisabled
        : switch (effectiveTone) {
            DsFieldHelperTone.error => colors.error,
            DsFieldHelperTone.success => colors.success,
            DsFieldHelperTone.neutral => colors.textSecondary,
          };

    final bool canShowClear =
        widget.showClear && !isDisabled && !widget.readOnly && _hasText;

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
        AnimatedContainer(
          duration: DsMotion.resolve(context, DsMotion.fast),
          curve: DsMotion.standard,
          constraints: BoxConstraints(minHeight: minHeight),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: layout.controlBorderRadius,
            border: Border.all(color: borderColor, width: layout.borderDefault),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: layout.insetLg,
            vertical: verticalPadding,
          ),
          child: Row(
            children: [
              if (widget.leadingIcon != null) ...[
                Icon(
                  widget.leadingIcon,
                  size: DsSizes.iconCompact,
                  color: iconColor,
                ),
                SizedBox(width: layout.gapMd),
              ],
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  readOnly: widget.readOnly,
                  obscureText: widget.obscureText,
                  enableSuggestions: widget.enableSuggestions,
                  autocorrect: widget.autocorrect,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  maxLength: widget.maxLength,
                  buildCounter: (
                    context, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: typography.bodyMd.copyWith(
                    color: isDisabled
                        ? colors.textDisabled
                        : colors.textPrimary,
                  ),
                  cursorColor: colors.primary,
                  decoration: InputDecoration(
                    isDense: true,
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    hintText: widget.placeholder,
                    hintStyle: typography.bodyMd.copyWith(
                      color: isDisabled
                          ? colors.textDisabled
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
              if (canShowClear) ...[
                SizedBox(width: layout.gapSm),
                Semantics(
                  button: true,
                  label: widget.clearTooltip ?? 'Clear',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _handleClear,
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: const EdgeInsets.all(DsSpacing.s1),
                        child: Container(
                          width: DsSizes.iconCompact,
                          height: DsSizes.iconCompact,
                          decoration: BoxDecoration(
                            color: colors.surfaceSubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (widget.trailing != null) ...[
                SizedBox(width: layout.gapSm),
                widget.trailing!,
              ],
            ],
          ),
        ),
        if ((footerMessage != null && footerMessage.isNotEmpty) ||
            _shouldShowCounter(hasError)) ...[
          const SizedBox(height: DsSpacing.s1 + DsSpacing.half),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: (footerMessage != null && footerMessage.isNotEmpty)
                    ? DsFieldHelperRow(
                        message: footerMessage,
                        color: footerColor,
                        showErrorIcon: hasError,
                      )
                    : const SizedBox.shrink(),
              ),
              if (_shouldShowCounter(hasError)) ...[
                SizedBox(width: layout.gapSm),
                Text(
                  '${_controller.text.characters.length}/${widget.maxLength}',
                  style: typography.caption.copyWith(
                    color: hasError ? colors.error : colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  bool _shouldShowCounter(bool hasError) {
    final max = widget.maxLength;
    if (max == null) return false;
    final threshold = widget.counterRevealThreshold;
    if (threshold == null) return true;
    return hasError || _controller.text.characters.length >= threshold;
  }
}

/// Shared accessible helper/error message row used by text inputs and text areas.
class DsFieldHelperRow extends StatelessWidget {
  const DsFieldHelperRow({
    required this.message,
    required this.color,
    this.showErrorIcon = false,
    super.key,
  });

  final String message;
  final Color color;
  final bool showErrorIcon;

  @override
  Widget build(BuildContext context) {
    final typography = context.dsTypography;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showErrorIcon) ...[
          Icon(Icons.cancel_outlined, size: 14, color: color),
          const SizedBox(width: DsSpacing.s1 + DsSpacing.half),
        ],
        Expanded(
          child: Text(
            message,
            style: typography.caption.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
