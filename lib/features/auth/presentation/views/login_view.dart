import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/service_unavailable_alert.dart';
import 'package:flutter/material.dart';

/// Returns `true` when [failure] indicates the backend service did not respond.
bool isAuthServiceUnavailableFailure(AuthFailure? failure) =>
    failure is ServiceUnavailableFailure ||
    failure is ConnectionFailedFailure ||
    failure is TimedOutFailure;

/// Localized alert heading for predicted authentication failures.
String describeAuthFailureTitle(AppLocalizations l10n, AuthFailure? failure) {
  return switch (failure) {
    null => '',
    InvalidCredentialsFailure() => l10n.loginInvalidCredentialsTitle,
    ServiceUnavailableFailure() ||
    ConnectionFailedFailure() ||
    TimedOutFailure() => l10n.serviceUnavailableTitle,
    _ => l10n.loginErrorTitle,
  };
}

/// User-facing guidance for every predicted authentication failure,
/// resolved from the current locale. Raw server messages never reach
/// the screen.
String describeAuthFailure(AppLocalizations l10n, AuthFailure? failure) {
  return switch (failure) {
    null => '',
    InvalidCredentialsFailure() => l10n.loginInvalidCredentials,
    InvalidRequestFailure() => l10n.loginInvalidRequest,
    PermissionDeniedFailure() => l10n.loginPermissionDenied,
    RateLimitedFailure(retryAfter: final retryAfter) =>
      retryAfter == null || retryAfter < Duration.zero
          ? l10n.loginRateLimited
          : l10n.loginRetryAfter(retryAfter.inSeconds),
    ServiceUnavailableFailure() ||
    ConnectionFailedFailure() ||
    TimedOutFailure() => l10n.serviceUnavailableMessage,
    SecureStorageFailure() => l10n.loginSecureStorageFailed,
    CancelledFailure() => l10n.loginCancelled,
    UnexpectedResponseFailure() => l10n.loginUnexpected,
  };
}

/// Sign-in form of the auth slice styled with the Unified Mobile Design System
/// (Doop Flow 1 — `Auth · Sign In`).
///
/// Receives state and callbacks explicitly; typed credentials never travel
/// through the view API.
class LoginView extends StatelessWidget {
  const LoginView({
    required this.canSubmit,
    required this.isSubmitting,
    required this.failure,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onSubmit,
    required this.passwordController,
    this.onDismissFailure,
    this.onForgotPassword,
    this.onSignUp,
    super.key,
  });

  const LoginView.unavailable({this.onForgotPassword, this.onSignUp, super.key})
    : canSubmit = false,
      isSubmitting = false,
      failure = null,
      onEmailChanged = null,
      onPasswordChanged = null,
      onSubmit = null,
      onDismissFailure = null,
      passwordController = null;

  final TextEditingController? passwordController;

  /// Whether a new attempt may start (no in-flight submit, no wait).
  final bool canSubmit;
  final bool isSubmitting;
  final AuthFailure? failure;

  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPasswordChanged;
  final VoidCallback? onSubmit;
  final VoidCallback? onDismissFailure;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onSignUp;

  @override
  Widget build(BuildContext context) {
    final configured = onSubmit != null;
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    return Scaffold(
      backgroundColor: colors.surface,
      body: AppContent.auth(
        builder: (context, metrics) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.loginWelcomeBack,
              textAlign: TextAlign.center,
              style: typography.headlineLg.copyWith(color: colors.textPrimary),
            ),
            SizedBox(height: layout.gapSm),
            Text(
              l10n.loginSubtitle,
              textAlign: TextAlign.center,
              style: typography.bodySm.copyWith(color: colors.textSecondary),
            ),
            SizedBox(height: layout.gapXl),
            if (!configured) ...[
              DsAlert(
                tone: DsAlertTone.info,
                title: l10n.loginUnavailableTitle,
                message: l10n.loginUnavailable,
              ),
              SizedBox(height: layout.gapLg),
            ] else if (failure != null) ...[
              if (isAuthServiceUnavailableFailure(failure))
                buildServiceUnavailableAlert(
                  context,
                  onDismiss: onDismissFailure,
                )
              else
                DsAlert(
                  tone: DsAlertTone.error,
                  title: describeAuthFailureTitle(l10n, failure),
                  message: describeAuthFailure(l10n, failure),
                ),
              SizedBox(height: layout.gapLg),
            ],
            DsTextInput(
              label: l10n.loginEmailLabel,
              enabled: configured && !isSubmitting,
              leadingIcon: Icons.mail_outline,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              onChanged: onEmailChanged,
            ),
            SizedBox(height: layout.gapLg),
            DsPasswordInput(
              label: l10n.loginPasswordLabel,
              enabled: configured && !isSubmitting,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              controller: passwordController,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: canSubmit ? (_) => onSubmit?.call() : null,
              onChanged: onPasswordChanged,
            ),
            if (onForgotPassword != null) ...[
              SizedBox(height: layout.gapXs),
              Align(
                alignment: Alignment.centerRight,
                child: DsLink(
                  label: l10n.loginForgotPassword,
                  onTap: isSubmitting ? null : onForgotPassword,
                ),
              ),
              SizedBox(height: layout.gapMd),
            ] else
              SizedBox(height: layout.gapXl),
            DsButton(
              label: isSubmitting ? l10n.loginSigningIn : l10n.loginSignIn,
              variant: DsButtonVariant.primary,
              fullWidth: true,
              isLoading: isSubmitting,
              onPressed: canSubmit ? onSubmit : null,
            ),
            if (onSignUp != null) ...[
              SizedBox(height: layout.gapLg),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: DsSpacing.s1,
                children: [
                  Text(
                    l10n.loginNoAccountPrompt,
                    style: typography.bodySm.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  DsLink(
                    label: l10n.loginSignUpLink,
                    onTap: isSubmitting ? null : onSignUp,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
