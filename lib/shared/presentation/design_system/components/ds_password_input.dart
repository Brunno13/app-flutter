import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Password input following Doop's `PasswordInput` specification.
///
/// Disables suggestions and autocorrect by default and provides an accessible
/// show/hide visibility toggle.
class DsPasswordInput extends StatefulWidget {
  const DsPasswordInput({
    required this.showPasswordTooltip,
    required this.hidePasswordTooltip,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.helperTone = DsFieldHelperTone.neutral,
    this.leadingIcon = Icons.lock_outline,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.obscureText,
    this.onToggleVisibility,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String showPasswordTooltip;
  final String hidePasswordTooltip;
  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final DsFieldHelperTone helperTone;
  final IconData? leadingIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final bool? obscureText;
  final VoidCallback? onToggleVisibility;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<DsPasswordInput> createState() => _DsPasswordInputState();
}

class _DsPasswordInputState extends State<DsPasswordInput> {
  bool _obscure = true;

  bool get _isObscured => widget.obscureText ?? _obscure;

  void _toggle() {
    final external = widget.onToggleVisibility;
    if (external != null) {
      external();
      return;
    }
    setState(() => _obscure = !_obscure);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final obscured = _isObscured;
    final tooltip = obscured
        ? widget.showPasswordTooltip
        : widget.hidePasswordTooltip;

    return DsTextInput(
      label: widget.label,
      placeholder: widget.placeholder,
      helperText: widget.helperText,
      errorText: widget.errorText,
      helperTone: widget.helperTone,
      leadingIcon: widget.leadingIcon,
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: obscured,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      trailing: Semantics(
        button: true,
        enabled: widget.enabled,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.enabled ? _toggle : null,
              borderRadius: BorderRadius.circular(DsRadius.xs),
              child: Padding(
                padding: const EdgeInsets.all(DsSpacing.s1),
                child: Icon(
                  obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: DsSizes.iconSm,
                  color: widget.enabled
                      ? colors.textSecondary
                      : colors.textDisabled,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
