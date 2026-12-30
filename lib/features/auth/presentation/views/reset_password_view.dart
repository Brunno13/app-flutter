import 'package:app_flutter/features/auth/presentation/widgets/auth_back_header.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/service_unavailable_alert.dart';
import 'package:flutter/material.dart';

/// Example Reset Password screen matching Doop Flow 1 (`Auth · Reset Password`).
///
/// Validates the email locally and displays the predicted service unavailable
/// error upon submission, since the reference API Quarkus v1.6.0 does not
/// expose a public password-recovery endpoint.
class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({required this.onBackToLogin, super.key});

  final VoidCallback onBackToLogin;

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _emailController = TextEditingController();

  bool _submitted = false;
  bool _serviceUnavailable = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool get _hasEmail => _emailController.text.trim().isNotEmpty;

  String? _emailError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return authEmailPattern.hasMatch(_emailController.text.trim())
        ? null
        : l10n.signUpEmailError;
  }

  void _handleSubmit(AppLocalizations l10n) {
    setState(() {
      _submitted = true;
      _serviceUnavailable = _emailError(l10n) == null;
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
                bottomPadding: DsSpacing.s10,
                builder: (context, metrics) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.resetPasswordTitle,
                      textAlign: TextAlign.center,
                      style: typography.headlineLg.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    SizedBox(height: layout.gapSm),
                    Text(
                      l10n.resetPasswordSubtitle,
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
                      label: l10n.signUpEmailLabel,
                      controller: _emailController,
                      errorText: _emailError(l10n),
                      leadingIcon: Icons.mail_outline,
                      showClear: true,
                      clearTooltip: l10n.actionClear,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      onChanged: (_) => setState(() {
                        if (_serviceUnavailable) _serviceUnavailable = false;
                      }),
                      onSubmitted: _hasEmail
                          ? (_) => _handleSubmit(l10n)
                          : null,
                    ),
                    SizedBox(height: layout.gapXl),
                    DsButton(
                      label: l10n.resetPasswordSendLink,
                      variant: DsButtonVariant.primary,
                      fullWidth: true,
                      onPressed: _hasEmail ? () => _handleSubmit(l10n) : null,
                    ),
                    SizedBox(height: layout.gapMd),
                    DsButton(
                      label: l10n.resetPasswordBackToLogin,
                      variant: DsButtonVariant.text,
                      fullWidth: true,
                      onPressed: widget.onBackToLogin,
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
