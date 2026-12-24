import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/app_password_field.dart';
import 'package:app_flutter/shared/presentation/app_switch.dart';
import 'package:app_flutter/shared/presentation/settings_card.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Maps the transient biometric feedback to its localized guidance.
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

/// Maps account/password/session failures to localized guidance.
String describeSecurityFailure(AppLocalizations l10n, SecurityFailure failure) {
  if (failure is InvalidPasswordFailure) {
    return switch (failure.issue) {
      PasswordPolicyIssue.empty => l10n.securityPasswordEmpty,
      PasswordPolicyIssue.tooShort => l10n.securityPasswordTooShort,
      PasswordPolicyIssue.tooLong => l10n.securityPasswordTooLong,
      PasswordPolicyIssue.sameAsCurrent => l10n.securityPasswordSameAsCurrent,
    };
  }
  if (failure is IncorrectCurrentPasswordFailure) {
    return l10n.securityPasswordIncorrect;
  }
  if (failure is PasswordRateLimitedFailure) {
    final wait = failure.retryAfter;
    if (wait != null) {
      return l10n.securityPasswordRetryAfter(wait.inSeconds);
    }
    return l10n.securityPasswordRateLimited;
  }
  if (failure is InvalidSessionIdFailure || failure is InvalidRequestFailure) {
    return l10n.securityInvalidRequest;
  }
  if (failure is SessionRevokedFailure) {
    return l10n.securitySessionRevoked;
  }
  if (failure is SessionRenewedRetryFailure) {
    return l10n.securitySessionRenewedRetry;
  }
  if (failure is ConnectionFailedFailure) {
    return l10n.securityConnectionFailed;
  }
  if (failure is TimedOutFailure) {
    return l10n.securityTimedOut;
  }
  if (failure is CancelledFailure) {
    return l10n.securityCancelled;
  }
  if (failure is ServiceUnavailableFailure) {
    return l10n.securityServiceUnavailable;
  }
  return l10n.securityUnexpected;
}

String _availabilityGuidance(
  AppLocalizations l10n,
  BiometricAvailability? availability,
) => switch (availability) {
  BiometricAvailability.noHardware => l10n.securityBiometricUnsupported,
  BiometricAvailability.notEnrolled => l10n.securityBiometricNotEnrolled,
  BiometricAvailability.queryFailed => l10n.securityBiometricQueryFailed,
  _ => '',
};

/// Security screen view: renders password update, biometric unlock and active
/// device sessions using the central theme. It owns no view-model and never
/// imports Data.
class SecurityView extends StatelessWidget {
  const SecurityView({
    required this.isLoading,
    this.isConfirming = false,
    required this.availability,
    required this.switchIsOn,
    required this.canToggle,
    required this.feedback,
    required this.onToggle,
    this.hasAccountActions = false,
    this.currentPasswordController,
    this.newPasswordController,
    this.onPasswordChanged,
    this.isChangingPassword = false,
    this.isPasswordRateLimited = false,
    this.passwordFailure,
    this.onUpdatePassword,
    this.sessions = const [],
    this.isLoadingSessions = false,
    this.sessionsFailure,
    this.revokingSessionId,
    this.isRevokingOthers = false,
    this.onRetrySessions,
    this.onRevokeSession,
    this.onRevokeOtherSessions,
    super.key,
  });

  final bool isLoading;
  final bool isConfirming;
  final BiometricAvailability? availability;
  final bool switchIsOn;
  final bool canToggle;
  final SecurityFeedback? feedback;
  final ValueChanged<bool> onToggle;

  final bool hasAccountActions;
  final TextEditingController? currentPasswordController;
  final TextEditingController? newPasswordController;
  final VoidCallback? onPasswordChanged;
  final bool isChangingPassword;
  final bool isPasswordRateLimited;
  final SecurityFailure? passwordFailure;
  final VoidCallback? onUpdatePassword;

  final List<ActiveSession> sessions;
  final bool isLoadingSessions;
  final SecurityFailure? sessionsFailure;
  final String? revokingSessionId;
  final bool isRevokingOthers;
  final VoidCallback? onRetrySessions;
  final ValueChanged<ActiveSession>? onRevokeSession;
  final VoidCallback? onRevokeOtherSessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final headingStyle = theme.textTheme.headlineSmall;
    final guidance = _availabilityGuidance(l10n, availability);
    final disabledHint = !canToggle && guidance.isNotEmpty ? guidance : null;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final hasOtherSessions = sessions.any((session) => !session.current);
    final passwordSectionEnabled = hasAccountActions && !isChangingPassword;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: AppContent(
        narrow: true,
        centered: false,
        builder: (context, metrics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.securityChangePassword, style: headingStyle),
              SizedBox(height: metrics.gap),
              _buildPasswordForm(
                context,
                metrics,
                l10n,
                enabled: passwordSectionEnabled,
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
              Text(l10n.securityActiveSessions, style: headingStyle),
              SizedBox(height: AppLayout.sm),
              Text(
                l10n.securityActiveSessionsDescription,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (hasAccountActions) ...[
                SizedBox(height: metrics.gap),
                _buildSessionsSection(
                  context,
                  metrics,
                  l10n,
                  hasOtherSessions: hasOtherSessions,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildPasswordForm(
    BuildContext context,
    ContentMetrics metrics,
    AppLocalizations l10n, {
    required bool enabled,
  }) {
    if (!hasAccountActions) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            enabled: false,
            hint: l10n.securityComingSoon,
            child: AppPasswordField(
              enabled: false,
              labelText: l10n.securityCurrentPassword,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
            ),
          ),
          SizedBox(height: metrics.gap),
          Semantics(
            enabled: false,
            hint: l10n.securityComingSoon,
            child: AppPasswordField(
              enabled: false,
              labelText: l10n.securityNewPassword,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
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
        ],
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentCtrl = currentPasswordController;
    final newCtrl = newPasswordController;
    final listenable = Listenable.merge([currentCtrl, newCtrl]);
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final currentText = currentCtrl?.text ?? '';
        final newText = newCtrl?.text ?? '';
        final hasAnyInput = currentText.isNotEmpty || newText.isNotEmpty;
        final isPolicyValid =
            SecurityPasswordPolicy.validate(
              currentPassword: currentText,
              newPassword: newText,
            ) ==
            null;
        final hintColor = !hasAnyInput
            ? colors.onSurfaceVariant
            : isPolicyValid
            ? colors.tertiary
            : colors.error;
        final showServerFailure =
            passwordFailure != null &&
            passwordFailure is! InvalidPasswordFailure;
        final canSubmit =
            enabled &&
            !isPasswordRateLimited &&
            isPolicyValid &&
            onUpdatePassword != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPasswordField(
              controller: currentCtrl,
              enabled: enabled,
              labelText: l10n.securityCurrentPassword,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onPasswordChanged?.call(),
            ),
            SizedBox(height: metrics.gap),
            AppPasswordField(
              controller: newCtrl,
              enabled: enabled,
              labelText: l10n.securityNewPassword,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onPasswordChanged?.call(),
              onSubmitted: canSubmit ? (_) => onUpdatePassword?.call() : null,
            ),
            const SizedBox(height: AppLayout.sm),
            Text(
              l10n.securityPasswordPolicyHint,
              style: theme.textTheme.bodySmall?.copyWith(color: hintColor),
            ),
            if (showServerFailure) ...[
              const SizedBox(height: AppLayout.xs),
              AppMessage(
                describeSecurityFailure(l10n, passwordFailure!),
                error: true,
              ),
            ],
            SizedBox(height: metrics.gap),
            FilledButton(
              onPressed: canSubmit ? onUpdatePassword : null,
              child: Text(
                isChangingPassword
                    ? l10n.securityPasswordUpdating
                    : l10n.securityUpdatePassword,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSessionsSection(
    BuildContext context,
    ContentMetrics metrics,
    AppLocalizations l10n, {
    required bool hasOtherSessions,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateFormat = DateFormat.yMd(l10n.localeName);
    final busyAny = revokingSessionId != null || isRevokingOthers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoadingSessions && sessions.isEmpty) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: AppLayout.sm),
          Text(
            l10n.securitySessionsLoading,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ] else if (sessionsFailure != null && sessions.isEmpty) ...[
          AppMessage(
            describeSecurityFailure(l10n, sessionsFailure!),
            error: true,
          ),
          Center(
            child: TextButton(
              onPressed: isLoadingSessions ? null : onRetrySessions,
              child: Text(l10n.securityRetry),
            ),
          ),
        ] else if (sessions.isEmpty) ...[
          SettingsCard(
            metrics: metrics,
            icon: Icon(Icons.info_outline, color: colors.onSurfaceVariant),
            title: l10n.securityNoOtherSessions,
          ),
        ] else ...[
          if (sessionsFailure != null) ...[
            AppMessage(
              describeSecurityFailure(l10n, sessionsFailure!),
              error: true,
            ),
            const SizedBox(height: AppLayout.sm),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: metrics.gap,
            children: [
              for (final session in sessions)
                _SessionCard(
                  metrics: metrics,
                  session: session,
                  formattedDate: dateFormat.format(
                    session.lastUsedAt.toLocal(),
                  ),
                  isRevoking: revokingSessionId == session.id,
                  disableActions: busyAny || isLoadingSessions,
                  onRevoke: onRevokeSession == null
                      ? null
                      : () => onRevokeSession!(session),
                ),
            ],
          ),
          if (hasOtherSessions) ...[
            SizedBox(height: metrics.gap),
            OutlinedButton(
              onPressed: busyAny || isLoadingSessions
                  ? null
                  : onRevokeOtherSessions,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error),
                minimumSize: const Size.fromHeight(AppLayout.actionHeight),
              ),
              child: isRevokingOthers
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.securityRevokeOtherSessions),
            ),
          ] else ...[
            SizedBox(height: metrics.gap),
            SettingsCard(
              metrics: metrics,
              icon: Icon(Icons.info_outline, color: colors.onSurfaceVariant),
              title: l10n.securityNoOtherActiveSessions,
            ),
          ],
        ],
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.metrics,
    required this.session,
    required this.formattedDate,
    required this.isRevoking,
    required this.disableActions,
    required this.onRevoke,
  });

  final ContentMetrics metrics;
  final ActiveSession session;
  final String formattedDate;
  final bool isRevoking;
  final bool disableActions;
  final VoidCallback? onRevoke;

  bool get _looksMobile {
    final agent = (session.userAgent ?? '').toLowerCase();
    return agent.contains('iphone') ||
        agent.contains('ipad') ||
        agent.contains('android') ||
        agent.contains('mobile');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final label = (session.userAgent != null && session.userAgent!.isNotEmpty)
        ? session.userAgent!
        : l10n.securityUnknownDevice;
    final ip = session.ipAddress;
    final metadata = (ip != null && ip.isNotEmpty)
        ? '${l10n.securitySessionIpLabel(ip)} · $formattedDate'
        : formattedDate;
    return Card(
      shape: session.current
          ? RoundedRectangleBorder(
              borderRadius: AppLayout.radius,
              side: BorderSide(color: colors.primary, width: 1.5),
            )
          : null,
      child: Padding(
        padding: metrics.panelPadding,
        child: Row(
          children: [
            Icon(
              _looksMobile ? Icons.smartphone : Icons.computer,
              color: session.current ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: AppLayout.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (session.current) ...[
                    const SizedBox(height: AppLayout.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppLayout.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppLayout.xs),
                      ),
                      child: Text(
                        l10n.securityCurrentSession,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppLayout.xs),
                  Text(
                    metadata,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppLayout.sm),
            SizedBox(
              width: kMinInteractiveDimension,
              height: kMinInteractiveDimension,
              child: isRevoking
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: l10n.securityRevokeSession,
                      onPressed: disableActions ? null : onRevoke,
                      icon: Icon(Icons.delete_outline, color: colors.error),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
