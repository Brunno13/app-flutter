import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/app_password_field.dart';
import 'package:flutter/material.dart';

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
    ServiceUnavailableFailure() => l10n.loginServiceUnavailable,
    ConnectionFailedFailure() => l10n.loginConnectionFailed,
    SecureStorageFailure() => l10n.loginSecureStorageFailed,
    TimedOutFailure() => l10n.loginTimedOut,
    CancelledFailure() => l10n.loginCancelled,
    UnexpectedResponseFailure() => l10n.loginUnexpected,
  };
}

/// Sign-in form of the auth slice.
///
/// Receives state and callbacks explicitly; the fields render themselves,
/// so typed credentials never travel through the view API. The route wraps
/// it in an Observer when it consumes the auth ViewModel. The layout
/// follows the AFT-25 visual reference: a centered greeting, the two
/// credential fields and the full-width sign-in action.
class LoginView extends StatelessWidget {
  const LoginView({
    required this.canSubmit,
    required this.isSubmitting,
    required this.failure,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onSubmit,
    required this.passwordController,
    super.key,
  });

  const LoginView.unavailable({super.key})
    : canSubmit = false,
      isSubmitting = false,
      failure = null,
      onEmailChanged = null,
      onPasswordChanged = null,
      onSubmit = null,
      passwordController = null;

  final TextEditingController? passwordController;

  /// Whether a new attempt may start (no in-flight submit, no wait).
  final bool canSubmit;
  final bool isSubmitting;
  final AuthFailure? failure;

  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPasswordChanged;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final configured = onSubmit != null;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: AppContent(
        builder: (context, metrics) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.loginWelcomeBack,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppLayout.xxl),
            TextField(
              enabled: configured && !isSubmitting,
              decoration: InputDecoration(labelText: l10n.loginEmailLabel),
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              onChanged: onEmailChanged,
            ),
            SizedBox(height: metrics.gap),
            AppPasswordField(
              enabled: configured && !isSubmitting,
              labelText: l10n.loginPasswordLabel,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              controller: passwordController,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: canSubmit ? (_) => onSubmit?.call() : null,
              onChanged: onPasswordChanged,
            ),
            if (!configured)
              AppMessage(l10n.loginUnavailable)
            else if (failure != null)
              AppMessage(describeAuthFailure(l10n, failure), error: true)
            else
              SizedBox(height: metrics.gap),
            ElevatedButton(
              onPressed: canSubmit ? onSubmit : null,
              child: Text(
                isSubmitting ? l10n.loginSigningIn : l10n.loginSignIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
