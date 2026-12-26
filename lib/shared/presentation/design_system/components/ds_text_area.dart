import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Multi-line text area following Doop's `TextArea` specification:
/// expandable `108px` minimum height, persistent label, helper/error message
/// with non-color error icon, and optional character counter.
class DsTextArea extends StatefulWidget {
  const DsTextArea({
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.minLines = 4,
    this.maxLines,
    this.maxLength,
    this.showCounter = true,
    this.onChanged,
    super.key,
  });

  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final int minLines;
  final int? maxLines;
  final int? maxLength;
  final bool showCounter;
  final ValueChanged<String>? onChanged;

  @override
  State<DsTextArea> createState() => _DsTextAreaState();
}

class _DsTextAreaState extends State<DsTextArea> {
  FocusNode? _ownedFocusNode;
  TextEditingController? _ownedController;

  FocusNode get _focusNode => widget.focusNode ?? _ownedFocusNode!;
  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) _ownedFocusNode = FocusNode();
    if (widget.controller == null) _ownedController = TextEditingController();
    _focusNode.addListener(_onChange);
    _controller.addListener(_onChange);
  }

  @override
  void didUpdateWidget(covariant DsTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(_onChange);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _focusNode.addListener(_onChange);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(_onChange);
      if (widget.controller == null && _ownedController == null) {
        _ownedController = TextEditingController();
      }
      _controller.addListener(_onChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onChange);
    _controller.removeListener(_onChange);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final bool hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final bool isDisabled = !widget.enabled;
    final bool isFocused = _focusNode.hasFocus && !isDisabled;

    final Color labelColor = isDisabled
        ? colors.textDisabled
        : isFocused
        ? colors.textPrimary
        : colors.textSecondary;

    final Color fillColor = isDisabled ? colors.surfaceSubtle : colors.surface;
    final Color borderColor = isDisabled
        ? colors.divider
        : hasError
        ? colors.error
        : isFocused
        ? colors.focusRing
        : colors.border;

    final Color footerColor = isDisabled
        ? colors.textDisabled
        : hasError
        ? colors.error
        : colors.textSecondary;

    final String? message = hasError ? widget.errorText : widget.helperText;
    final String? counterText = widget.showCounter && widget.maxLength != null
        ? '${_controller.text.characters.length} / ${widget.maxLength}'
        : null;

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
          constraints: const BoxConstraints(minHeight: 108),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: layout.controlBorderRadius,
            border: Border.all(color: borderColor, width: layout.borderDefault),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: layout.insetLg,
            vertical: layout.insetMd,
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            enabled: widget.enabled,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            onChanged: widget.onChanged,
            style: typography.bodyMd.copyWith(
              color: isDisabled ? colors.textDisabled : colors.textPrimary,
            ),
            cursorColor: colors.primary,
            decoration: InputDecoration(
              isDense: true,
              isCollapsed: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
              hintText: widget.placeholder,
              hintStyle: typography.bodyMd.copyWith(
                color: isDisabled ? colors.textDisabled : colors.textSecondary,
              ),
            ),
          ),
        ),
        if ((message != null && message.isNotEmpty) || counterText != null) ...[
          const SizedBox(height: DsSpacing.s1 + DsSpacing.half),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: message != null && message.isNotEmpty
                    ? DsFieldHelperRow(
                        message: message,
                        color: footerColor,
                        showErrorIcon: hasError,
                      )
                    : const SizedBox.shrink(),
              ),
              if (counterText != null) ...[
                SizedBox(width: layout.gapSm),
                Text(
                  counterText,
                  style: typography.caption.copyWith(color: footerColor),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
