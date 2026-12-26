import 'package:app_flutter/features/security/presentation/biometric_gate_controller.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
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
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: colors.surface,
      body: AppContent(
        narrow: true,
        centered: true,
        builder: (context, metrics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Center(
                child: DsIconBox.hero(
                  icon: Icons.lock_outline,
                  tone: DsIconBoxTone.primary,
                ),
              ),
              const SizedBox(height: DsSpacing.s5),
              Text(
                l10n.securityLockTitle,
                textAlign: TextAlign.center,
                style: typography.headlineMd.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: DsSpacing.s2),
              Text(
                l10n.securityLockMessage,
                textAlign: TextAlign.center,
                style: typography.bodyMd.copyWith(color: colors.textSecondary),
              ),
              if (feedback != null) ...[
                const SizedBox(height: DsSpacing.s5),
                DsAlert(
                  tone: DsAlertTone.error,
                  title: l10n.securityBiometricErrorTitle,
                  message: describeBiometricGateFeedback(l10n, feedback!),
                ),
              ],
              const SizedBox(height: DsSpacing.s6),
              if (isUnlocking)
                const Center(child: DsLoadingIndicator())
              else if (canRetry)
                DsButton(
                  label: l10n.securityLockRetry,
                  variant: DsButtonVariant.primary,
                  fullWidth: true,
                  onPressed: onRetry,
                ),
              const SizedBox(height: DsSpacing.s2),
              DsButton(
                label: l10n.securityLockSignOut,
                variant: DsButtonVariant.destructiveText,
                fullWidth: true,
                onPressed: isSigningOut ? null : onSignOut,
              ),
            ],
          );
        },
      ),
    );
  }
}
