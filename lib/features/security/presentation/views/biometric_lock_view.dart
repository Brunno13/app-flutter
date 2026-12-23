import 'package:app_flutter/features/security/presentation/biometric_gate_controller.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:flutter/material.dart';

/// Maps the gate feedback of one failed attempt to its localized guidance.
String describeBiometricGateFeedback(
  AppLocalizations l10n,
  BiometricGateFeedback feedback,
) => switch (feedback) {
  BiometricGateFeedback.cancelled => l10n.securityBiometricCancelled,
  BiometricGateFeedback.failed => l10n.securityBiometricFailed,
  BiometricGateFeedback.lockedOut => l10n.securityBiometricLockedOut,
  BiometricGateFeedback.permanentlyLockedOut =>
    l10n.securityBiometricPermanentlyLockedOut,
  BiometricGateFeedback.notAvailable => l10n.securityBiometricNotAvailable,
  BiometricGateFeedback.readFailed => l10n.securityBiometricReadFailed,
};

/// Cold-start lock screen rendered while the biometric gate is locked.
///
/// It blocks every private route: no navigation, no bottom bar, no profile
/// data. A failed attempt keeps the screen up (fail closed), offers a retry
/// while the biometrics remain enrolled and are not permanently locked, and
/// always offers sign-out to a new email and password login.
class BiometricLockView extends StatelessWidget {
  const BiometricLockView({
    required this.isUnlocking,
    this.isSigningOut = false,
    required this.feedback,
    required this.canRetry,
    required this.onRetry,
    required this.onSignOut,
    super.key,
  });

  final bool isUnlocking;
  final bool isSigningOut;
  final BiometricGateFeedback? feedback;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: AppContent(
        centered: true,
        builder: (context, metrics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: AppLayout.heroIcon,
                color: theme.colorScheme.primary,
              ),
              SizedBox(height: metrics.gap),
              Text(
                l10n.securityLockTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              SizedBox(height: AppLayout.sm),
              Text(
                l10n.securityLockMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (feedback != null) ...[
                SizedBox(height: metrics.gap),
                AppMessage(
                  describeBiometricGateFeedback(l10n, feedback!),
                  error: true,
                ),
              ],
              SizedBox(height: metrics.blockGap),
              if (isUnlocking)
                const Center(child: CircularProgressIndicator())
              else if (canRetry)
                FilledButton(
                  onPressed: onRetry,
                  child: Text(l10n.securityLockRetry),
                ),
              SizedBox(height: AppLayout.sm),
              TextButton(
                onPressed: isSigningOut ? null : onSignOut,
                style: AppButtonStyles.destructiveText(context),
                child: Text(l10n.securityLockSignOut),
              ),
            ],
          );
        },
      ),
    );
  }
}
