import 'dart:convert';

import 'package:app_flutter/features/auth/presentation/widgets/auth_back_header.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/service_unavailable_alert.dart';
import 'package:flutter/material.dart';

/// Example Create Account screen matching Doop Flow 1 (`Auth · Create Account`).
///
/// Performs local field validation aligned with the Quarkus password contract
/// (15+ Unicode code points and up to 72 UTF-8 bytes) and displays the
/// predicted service unavailable error upon submission, since the reference
/// API Quarkus v1.6.0 does not expose a public sign-up endpoint.
class CreateAccountView extends StatefulWidget {
  const CreateAccountView({required this.onSignIn, super.key});

  final VoidCallback onSignIn;

  @override
  State<CreateAccountView> createState() => _CreateAccountViewState();
}

class _CreateAccountViewState extends State<CreateAccountView> {
  static const int _minPasswordRunes = 15;
  static const int _maxPasswordUtf8Bytes = 72;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitted = false;
  bool _serviceUnavailable = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _hasAllFields =>
      _nameController.text.trim().isNotEmpty &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty &&
      _confirmController.text.isNotEmpty;

  String? _nameError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return _nameController.text.trim().characters.length < 2
        ? l10n.signUpNameError
        : null;
  }

  String? _emailError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return authEmailPattern.hasMatch(_emailController.text.trim())
        ? null
        : l10n.signUpEmailError;
  }

  String? _passwordError(AppLocalizations l10n) {
    if (!_submitted) return null;
    final value = _passwordController.text;
    if (value.runes.length < _minPasswordRunes) {
      return l10n.signUpPasswordError;
    }
    if (utf8.encode(value).length > _maxPasswordUtf8Bytes) {
      return l10n.signUpPasswordTooLongError;
    }
    return null;
  }

  String? _confirmError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return _confirmController.text != _passwordController.text
        ? l10n.signUpConfirmPasswordError
        : null;
  }

  void _handleSubmit(AppLocalizations l10n) {
    setState(() {
      _submitted = true;
      final valid =
          _nameError(l10n) == null &&
          _emailError(l10n) == null &&
          _passwordError(l10n) == null &&
          _confirmError(l10n) == null;
      _serviceUnavailable = valid;
      if (valid) {
        // Clear password fields after submission attempt, matching LoginPage
        // memory-hygiene behaviour while preserving the predicted error banner.
        _passwordController.clear();
        _confirmController.clear();
        _submitted = false;
      }
    });
  }

  void _onFieldChanged(String _) {
    setState(() {
      if (_serviceUnavailable) _serviceUnavailable = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBackHeader(),
            Expanded(
              child: AppContent.auth(
                builder: (context, metrics) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.signUpTitle,
                      textAlign: TextAlign.center,
                      style: typography.headlineLg.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    SizedBox(height: layout.gapSm),
                    Text(
                      l10n.signUpSubtitle,
                      textAlign: TextAlign.center,
                      style: typography.bodySm.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    SizedBox(height: layout.gapXl),
                    if (_serviceUnavailable) ...[
                      buildServiceUnavailableAlert(
                        context,
                        onDismiss: () =>
                            setState(() => _serviceUnavailable = false),
                      ),
                      SizedBox(height: layout.gapLg),
                    ],
                    DsTextInput(
                      label: l10n.signUpNameLabel,
                      leadingIcon: Icons.person_outline,
                      controller: _nameController,
                      errorText: _nameError(l10n),
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      onChanged: _onFieldChanged,
                    ),
                    SizedBox(height: layout.gapLg),
                    DsTextInput(
                      label: l10n.signUpEmailLabel,
                      leadingIcon: Icons.mail_outline,
                      controller: _emailController,
                      errorText: _emailError(l10n),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      onChanged: _onFieldChanged,
                    ),
                    SizedBox(height: layout.gapLg),
                    DsPasswordInput(
                      label: l10n.signUpPasswordLabel,
                      helperText: l10n.signUpPasswordHelper,
                      errorText: _passwordError(l10n),
                      controller: _passwordController,
                      showPasswordTooltip: l10n.securityShowPassword,
                      hidePasswordTooltip: l10n.securityHidePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: _onFieldChanged,
                    ),
                    SizedBox(height: layout.gapLg),
                    DsPasswordInput(
                      label: l10n.signUpConfirmPasswordLabel,
                      errorText: _confirmError(l10n),
                      controller: _confirmController,
                      showPasswordTooltip: l10n.securityShowPassword,
                      hidePasswordTooltip: l10n.securityHidePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: _onFieldChanged,
                      onSubmitted: _hasAllFields
                          ? (_) => _handleSubmit(l10n)
                          : null,
                    ),
                    SizedBox(height: layout.gapXl),
                    DsButton(
                      label: l10n.signUpSubmit,
                      variant: DsButtonVariant.primary,
                      fullWidth: true,
                      onPressed: _hasAllFields
                          ? () => _handleSubmit(l10n)
                          : null,
                    ),
                    SizedBox(height: layout.gapLg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: DsSpacing.s1,
                      children: [
                        Text(
                          l10n.signUpHaveAccountPrompt,
                          style: typography.bodySm.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        DsLink(
                          label: l10n.signUpSignInLink,
                          onTap: widget.onSignIn,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
