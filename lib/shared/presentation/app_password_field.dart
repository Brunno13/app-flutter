import 'package:flutter/material.dart';

/// Standard password input used across the app.
///
/// Always disables suggestions and autocorrect and renders a trailing eye
/// toggle to show or hide the typed secret. When [obscureText] and
/// [onToggleVisibility] are omitted, the widget manages its own visibility
/// state starting obscured.
class AppPasswordField extends StatefulWidget {
  const AppPasswordField({
    required this.labelText,
    required this.showPasswordTooltip,
    required this.hidePasswordTooltip,
    this.controller,
    this.enabled = true,
    this.obscureText,
    this.onToggleVisibility,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String labelText;
  final String showPasswordTooltip;
  final String hidePasswordTooltip;
  final TextEditingController? controller;
  final bool enabled;
  final bool? obscureText;
  final VoidCallback? onToggleVisibility;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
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
    final obscured = _isObscured;
    return TextField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: obscured,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.labelText,
        suffixIcon: IconButton(
          tooltip: obscured
              ? widget.showPasswordTooltip
              : widget.hidePasswordTooltip,
          icon: Icon(
            obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: widget.enabled ? _toggle : null,
        ),
      ),
    );
  }
}
