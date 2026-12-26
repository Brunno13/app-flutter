import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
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
/// device sessions using the central Design System. It owns no view-model and
/// never imports Data.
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
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final l10n = AppLocalizations.of(context)!;
    final guidance = _availabilityGuidance(l10n, availability);
    final disabledHint = !canToggle && guidance.isNotEmpty ? guidance : null;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final hasOtherSessions = sessions.any((session) => !session.current);
    final passwordSectionEnabled = hasAccountActions && !isChangingPassword;
    final biometricSubtitle = guidance.isEmpty
        ? (isIos
              ? l10n.securityBiometricSubtitleIos
              : l10n.securityBiometricSubtitleAndroid)
        : guidance;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: DsAppBar(title: l10n.securityTitle),
      body: AppContent(
        narrow: true,
        centered: false,
        builder: (context, metrics) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DsSectionHeader(title: l10n.securityChangePassword),
              const SizedBox(height: DsSpacing.s3),
              DsCard(
                child: _buildPasswordForm(
                  context,
                  l10n,
                  enabled: passwordSectionEnabled,
                ),
              ),
              const SizedBox(height: DsSpacing.s6),
              DsSectionHeader(title: l10n.securityBiometricAuthentication),
              const SizedBox(height: DsSpacing.s3),
              DsCard(
                child: Row(
                  children: [
                    DsIconBox(icon: Icons.lock_outline, muted: !canToggle),
                    const SizedBox(width: DsSpacing.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.securityBiometricUnlock,
                            style: typography.titleSm.copyWith(
                              color: canToggle
                                  ? colors.textPrimary
                                  : colors.textDisabled,
                            ),
                          ),
                          const SizedBox(height: DsSpacing.half),
                          Text(
                            biometricSubtitle,
                            style: typography.caption.copyWith(
                              color: canToggle
                                  ? colors.textSecondary
                                  : colors.textDisabled,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DsSpacing.s3),
                    Semantics(
                      enabled: canToggle,
                      hint: disabledHint,
                      child: DsSwitchToggle(
                        value: switchIsOn,
                        semanticLabel: l10n.securityBiometricUnlock,
                        onChanged: canToggle
                            ? (enabled) => onToggle(enabled)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              if (feedback != null) ...[
                const SizedBox(height: DsSpacing.s3),
                DsAlert(
                  tone: DsAlertTone.error,
                  title: l10n.securityBiometricErrorTitle,
                  message: describeSecurityFeedback(l10n, feedback!),
                ),
              ],
              if (isLoading || isConfirming) ...[
                const SizedBox(height: DsSpacing.s3),
                const Center(child: DsLoadingIndicator()),
              ],
              const SizedBox(height: DsSpacing.s6),
              DsSectionHeader(
                title: l10n.securityActiveSessions,
                subtitle: l10n.securityActiveSessionsDescription,
              ),
              if (hasAccountActions) ...[
                const SizedBox(height: DsSpacing.s3),
                _buildSessionsSection(
                  context,
                  l10n,
                  layout,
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
            child: DsPasswordInput(
              enabled: false,
              label: l10n.securityCurrentPassword,
              placeholder: l10n.securityCurrentPasswordHint,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
            ),
          ),
          const SizedBox(height: DsSpacing.s4),
          Semantics(
            enabled: false,
            hint: l10n.securityComingSoon,
            child: DsPasswordInput(
              enabled: false,
              label: l10n.securityNewPassword,
              placeholder: l10n.securityNewPasswordHint,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
            ),
          ),
          const SizedBox(height: DsSpacing.s4),
          Semantics(
            enabled: false,
            hint: l10n.securityComingSoon,
            child: DsButton(
              label: l10n.securityUpdatePassword,
              variant: DsButtonVariant.primary,
              fullWidth: true,
              onPressed: null,
            ),
          ),
        ],
      );
    }

    final colors = context.dsColors;
    final typography = context.dsTypography;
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
            ? colors.textSecondary
            : isPolicyValid
            ? colors.success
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
            DsPasswordInput(
              controller: currentCtrl,
              enabled: enabled,
              label: l10n.securityCurrentPassword,
              placeholder: l10n.securityCurrentPasswordHint,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onPasswordChanged?.call(),
            ),
            const SizedBox(height: DsSpacing.s4),
            DsPasswordInput(
              controller: newCtrl,
              enabled: enabled,
              label: l10n.securityNewPassword,
              placeholder: l10n.securityNewPasswordHint,
              showPasswordTooltip: l10n.securityShowPassword,
              hidePasswordTooltip: l10n.securityHidePassword,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onPasswordChanged?.call(),
              onSubmitted: canSubmit ? (_) => onUpdatePassword?.call() : null,
            ),
            const SizedBox(height: DsSpacing.s2),
            Text(
              l10n.securityPasswordPolicyHint,
              style: typography.caption.copyWith(color: hintColor),
            ),
            if (showServerFailure) ...[
              const SizedBox(height: DsSpacing.s3),
              DsAlert(
                tone: DsAlertTone.error,
                title: l10n.securityErrorTitle,
                message: describeSecurityFailure(l10n, passwordFailure!),
              ),
            ],
            const SizedBox(height: DsSpacing.s4),
            DsButton(
              label: isChangingPassword
                  ? l10n.securityPasswordUpdating
                  : l10n.securityUpdatePassword,
              variant: DsButtonVariant.primary,
              fullWidth: true,
              isLoading: isChangingPassword,
              onPressed: canSubmit ? onUpdatePassword : null,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSessionsSection(
    BuildContext context,
    AppLocalizations l10n,
    DsLayoutTokens layout, {
    required bool hasOtherSessions,
  }) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final dateFormat = DateFormat.yMd(l10n.localeName);
    final busyAny = revokingSessionId != null || isRevokingOthers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoadingSessions && sessions.isEmpty) ...[
          const Center(child: DsLoadingIndicator()),
          const SizedBox(height: DsSpacing.s2),
          Text(
            l10n.securitySessionsLoading,
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(color: colors.textSecondary),
          ),
        ] else if (sessionsFailure != null && sessions.isEmpty) ...[
          DsAlert(
            tone: DsAlertTone.error,
            title: l10n.securityErrorTitle,
            message: describeSecurityFailure(l10n, sessionsFailure!),
          ),
          const SizedBox(height: DsSpacing.s2),
          Center(
            child: DsButton(
              label: l10n.securityRetry,
              variant: DsButtonVariant.text,
              onPressed: isLoadingSessions ? null : onRetrySessions,
            ),
          ),
        ] else if (sessions.isEmpty) ...[
          _DiscreetInfoCard(message: l10n.securityNoOtherSessions),
        ] else ...[
          if (sessionsFailure != null) ...[
            DsAlert(
              tone: DsAlertTone.error,
              title: l10n.securityErrorTitle,
              message: describeSecurityFailure(l10n, sessionsFailure!),
            ),
            const SizedBox(height: DsSpacing.s3),
          ],
          DsCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < sessions.length; i++) ...[
                  if (i > 0)
                    DsDivider(
                      variant: DsDividerVariant.inset,
                      insetIndent: layout.dividerInsetLeading,
                    ),
                  _SessionRow(
                    session: sessions[i],
                    formattedDate: dateFormat.format(
                      sessions[i].lastUsedAt.toLocal(),
                    ),
                    isRevoking: revokingSessionId == sessions[i].id,
                    disableActions: busyAny || isLoadingSessions,
                    onRevoke: onRevokeSession == null
                        ? null
                        : () => onRevokeSession!(sessions[i]),
                  ),
                ],
              ],
            ),
          ),
          if (hasOtherSessions) ...[
            const SizedBox(height: DsSpacing.s4),
            DsButton(
              label: l10n.securityRevokeOtherSessions,
              variant: DsButtonVariant.destructive,
              fullWidth: true,
              isLoading: isRevokingOthers,
              onPressed: busyAny || isLoadingSessions
                  ? null
                  : onRevokeOtherSessions,
            ),
          ] else ...[
            const SizedBox(height: DsSpacing.s3),
            _DiscreetInfoCard(message: l10n.securityNoOtherActiveSessions),
          ],
        ],
      ],
    );
  }
}

class _DiscreetInfoCard extends StatelessWidget {
  const _DiscreetInfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    return DsCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DsSpacing.s4,
        vertical: DsSpacing.s3 + DsSpacing.half,
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: DsSizes.iconCompact,
            color: colors.textSecondary,
          ),
          const SizedBox(width: DsSpacing.s3),
          Expanded(
            child: Text(
              message,
              style: typography.bodySm.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.formattedDate,
    required this.isRevoking,
    required this.disableActions,
    required this.onRevoke,
  });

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
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final l10n = AppLocalizations.of(context)!;
    final label = (session.userAgent != null && session.userAgent!.isNotEmpty)
        ? session.userAgent!
        : l10n.securityUnknownDevice;
    final ip = session.ipAddress;
    final metadata = (ip != null && ip.isNotEmpty)
        ? '${l10n.securitySessionIpLabel(ip)} · $formattedDate'
        : formattedDate;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DsSpacing.s4,
        vertical: DsSpacing.s3,
      ),
      child: Row(
        children: [
          DsIconBox(
            icon: _looksMobile ? Icons.smartphone : Icons.computer,
            tone: session.current
                ? DsIconBoxTone.primary
                : DsIconBoxTone.neutral,
            muted: !session.current,
          ),
          const SizedBox(width: DsSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.titleSm.copyWith(color: colors.textPrimary),
                ),
                if (session.current) ...[
                  const SizedBox(height: DsSpacing.s1),
                  DsBadge(
                    label: l10n.securityCurrentSession,
                    tone: DsBadgeTone.primary,
                    showDot: true,
                  ),
                ],
                const SizedBox(height: DsSpacing.s1),
                Text(
                  metadata,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!session.current) ...[
            const SizedBox(width: DsSpacing.s2),
            if (isRevoking)
              SizedBox(
                width: DsSizes.touchTarget,
                height: DsSizes.touchTarget,
                child: const Center(
                  child: DsLoadingIndicator(size: DsLoadingSize.sm),
                ),
              )
            else
              DsIconButton(
                icon: Icons.delete_outline,
                variant: DsIconButtonVariant.destructive,
                size: DsIconButtonSize.sm,
                semanticLabel: l10n.securityRevokeSession,
                tooltip: l10n.securityRevokeSession,
                onPressed: disableActions ? null : onRevoke,
              ),
          ],
        ],
      ),
    );
  }
}
