import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:flutter/material.dart';

/// User-facing guidance for every predicted authentication failure.
///
/// Messages orient by the failure kind and the call context only; raw
/// server messages never reach the screen.
String describeAuthFailure(AuthFailure? failure) {
  return switch (failure) {
    null => '',
    InvalidCredentialsFailure() => 'Invalid email or password.',
    InvalidRequestFailure() => 'Check the sign-in fields and try again.',
    PermissionDeniedFailure() => 'You do not have permission to sign in.',
    RateLimitedFailure(retryAfter: final retryAfter) =>
      retryAfter == null || retryAfter <= Duration.zero
          ? 'Too many attempts. Try again later.'
          : 'Too many attempts. Try again in ${retryAfter.inSeconds} seconds.',
    ServiceUnavailableFailure() =>
      'The service is temporarily unavailable. Try again later.',
    ConnectionFailedFailure() =>
      'Could not reach the service. Check your connection.',
    SecureStorageFailure() =>
      'The session could not be saved securely. Try again later.',
    TimedOutFailure() => 'The service did not respond in time.',
    CancelledFailure() => 'Sign-in was cancelled.',
    UnexpectedResponseFailure() => 'Sign-in failed. Try again later.',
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Welcome back',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      enabled: configured && !isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Your email',
                      ),
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username],
                      onChanged: onEmailChanged,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      enabled: configured && !isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Your password',
                      ),
                      controller: passwordController,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: canSubmit ? (_) => onSubmit?.call() : null,
                      onChanged: onPasswordChanged,
                    ),
                    const SizedBox(height: 16),
                    if (!configured)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Sign-in is unavailable. This build has no server configured.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (failure != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          describeAuthFailure(failure),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ElevatedButton(
                      onPressed: canSubmit ? onSubmit : null,
                      child: Text(isSubmitting ? 'Signing in…' : 'Sign In'),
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
