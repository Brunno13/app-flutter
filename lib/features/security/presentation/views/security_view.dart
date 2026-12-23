import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/app_switch.dart';
import 'package:app_flutter/shared/presentation/settings_card.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

/// Maps the transient screen feedback to its localized guidance.
String describeSecurityFeedback(
  AppLocalizations l10n,
  SecurityFeedback feedback,
) => switch (feedback) {
  SecurityFeedback.cancelled => l10n.securityBiometricCancelled,
  SecurityFeedback.failed => l10n.securityBiometricFailed,
  SecurityFeedback.lockedOut => l10n.securityBiometricLockedOut,
  SecurityFeedback.permanentlyLockedOut =>
    l10n.securityBiometricPermanentlyLockedOut,
  SecurityFeedback.notAvailable => l10n.securityBiometricNotAvailable,
  SecurityFeedback.readFailed => l10n.securityBiometricReadFailed,
  SecurityFeedback.saveFailed => l10n.securityBiometricSaveFailed,
};

/// Guidance of the biometric card when the strict availability is not met.
String _availabilityGuidance(
  AppLocalizations l10n,
  BiometricAvailability? availability,
) => switch (availability) {
  BiometricAvailability.noHardware => l10n.securityBiometricUnsupported,
  BiometricAvailability.notEnrolled => l10n.securityBiometricNotEnrolled,
  BiometricAvailability.queryFailed => l10n.securityBiometricQueryFailed,
  _ => '',
};

/// Security screen view: renders the state passed by its page and forwards
/// actions. It owns no view-model and never imports Data.
///
/// The password change and active sessions sections are visual placeholders
/// planned for future tasks; only the biometric unlock is functional. The
/// biometric card stays off and disabled without the strict availability,
/// with localized guidance and an accessibility hint.
class SecurityView extends StatelessWidget {
  const SecurityView({
    required this.isLoading,
    this.isConfirming = false,
    required this.availability,
    required this.switchIsOn,
    required this.canToggle,
    required this.feedback,
    required this.onToggle,
    super.key,
  });

  final bool isLoading;
  final bool isConfirming;
  final BiometricAvailability? availability;
  final bool switchIsOn;
  final bool canToggle;
  final SecurityFeedback? feedback;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final headingStyle = theme.textTheme.headlineSmall;
    final guidance = _availabilityGuidance(l10n, availability);
    final disabledHint = !canToggle && guidance.isNotEmpty ? guidance : null;
    // The reference subtitle is platform-specific: Face ID / Touch ID on
    // iOS, biometrics / fingerprint / face on Android and other targets.
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: AppContent(
        narrow: true,
        centered: false,
        builder: (context, metrics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Planned section: the API has no password change contract
              // yet, so the fields and the button stay disabled.
              Text(l10n.securityChangePassword, style: headingStyle),
              SizedBox(height: metrics.gap),
              Semantics(
                enabled: false,
                hint: l10n.securityComingSoon,
                child: TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: l10n.securityCurrentPassword,
                  ),
                ),
              ),
              SizedBox(height: metrics.gap),
              Semantics(
                enabled: false,
                hint: l10n.securityComingSoon,
                child: TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: l10n.securityNewPassword,
                  ),
                ),
              ),
              SizedBox(height: metrics.gap),
              Semantics(
                enabled: false,
                hint: l10n.securityComingSoon,
                child: FilledButton(
                  onPressed: null,
                  child: Text(l10n.securityUpdatePassword),
                ),
              ),
              SizedBox(height: metrics.blockGap),
              Text(l10n.securityBiometricAuthentication, style: headingStyle),
              SizedBox(height: metrics.gap),
              SettingsCard(
                metrics: metrics,
                icon: const Icon(Icons.lock),
                title: l10n.securityBiometricUnlock,
                subtitle: guidance.isEmpty
                    ? (isIos
                          ? l10n.securityBiometricSubtitleIos
                          : l10n.securityBiometricSubtitleAndroid)
                    : guidance,
                trailing: Semantics(
                  enabled: canToggle,
                  hint: disabledHint,
                  child: AppSwitch(
                    value: switchIsOn,
                    onChanged: canToggle
                        ? (enabled) => onToggle(enabled)
                        : null,
                  ),
                ),
              ),
              if (feedback != null) ...[
                SizedBox(height: AppLayout.sm),
                AppMessage(
                  describeSecurityFeedback(l10n, feedback!),
                  error: true,
                ),
              ],
              if (isLoading || isConfirming) ...[
                SizedBox(height: AppLayout.sm),
                const Center(child: CircularProgressIndicator()),
              ],
              SizedBox(height: metrics.blockGap),
              // Planned section: listing and revocation belong to a future
              // task; this stage shows the description only.
              Text(l10n.securityActiveSessions, style: headingStyle),
              SizedBox(height: AppLayout.sm),
              Text(
                l10n.securityActiveSessionsDescription,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
