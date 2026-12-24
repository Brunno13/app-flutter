import 'dart:async';

import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/features/security/presentation/views/security_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Owns exactly one ViewModel for the lifetime of this route and refreshes
/// device biometric availability when returning from system settings.
class SecurityPage extends StatefulWidget {
  const SecurityPage({
    required this.createViewModel,
    this.onSessionRevoked,
    super.key,
  });

  final SecurityViewModel Function() createViewModel;
  final Future<void> Function()? onSessionRevoked;

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage>
    with WidgetsBindingObserver {
  late final SecurityViewModel _model;
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _model = widget.createViewModel();
    if (widget.onSessionRevoked != null) {
      _model.sessionRevokedHandler = widget.onSessionRevoked;
    }
    unawaited(_model.load());
    if (_model.hasAccountActions) {
      unawaited(_model.loadSessions());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_model.refreshAvailability());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _confirmAndUpdatePassword() async {
    final valid = _model.validatePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    if (!valid || _model.isPasswordRateLimited) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAppConfirmDialog(
      context,
      tone: AppDialogTone.info,
      title: l10n.securityPasswordConfirmTitle,
      message: l10n.securityPasswordConfirmMessage,
      confirmLabel: l10n.dialogConfirm,
      cancelLabel: l10n.dialogCancel,
    );
    if (!confirmed || !mounted) return;
    final updated = await _model.changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    if (!updated || !mounted) return;
    _currentPasswordController.clear();
    _newPasswordController.clear();
    await showAppNoticeDialog(
      context,
      tone: AppDialogTone.success,
      title: l10n.securityPasswordSuccessTitle,
      message: l10n.securityPasswordSuccessMessage,
      confirmLabel: l10n.dialogOk,
    );
  }

  Future<void> _confirmAndRevokeSession(ActiveSession session) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAppConfirmDialog(
      context,
      tone: AppDialogTone.destructive,
      title: l10n.securityRevokeConfirmTitle,
      message: session.current
          ? l10n.securityRevokeCurrentConfirmMessage
          : l10n.securityRevokeConfirmMessage,
      confirmLabel: l10n.dialogConfirm,
      cancelLabel: l10n.dialogCancel,
    );
    if (!confirmed || !mounted) return;
    final revoked = await _model.revokeSession(session);
    if (!revoked || !mounted || session.current) return;
    await showAppNoticeDialog(
      context,
      tone: AppDialogTone.success,
      title: l10n.securityRevokeSuccessTitle,
      message: l10n.securityRevokeSuccessMessage,
      confirmLabel: l10n.dialogOk,
    );
  }

  Future<void> _confirmAndRevokeOtherSessions() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAppConfirmDialog(
      context,
      tone: AppDialogTone.destructive,
      title: l10n.securityRevokeOthersConfirmTitle,
      message: l10n.securityRevokeOthersConfirmMessage,
      confirmLabel: l10n.dialogConfirm,
      cancelLabel: l10n.dialogCancel,
    );
    if (!confirmed || !mounted) return;
    final revoked = await _model.revokeOtherSessions();
    if (!revoked || !mounted) return;
    await showAppNoticeDialog(
      context,
      tone: AppDialogTone.success,
      title: l10n.securityRevokeOthersSuccessTitle,
      message: l10n.securityRevokeOthersSuccessMessage,
      confirmLabel: l10n.dialogOk,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Observer(
      builder: (_) => SecurityView(
        isLoading: _model.isLoading,
        isConfirming: _model.isConfirming,
        availability: _model.availability,
        switchIsOn: _model.switchIsOn,
        canToggle: _model.canToggle,
        feedback: _model.feedback,
        onToggle: (enabled) => unawaited(
          _model.setBiometricEnabled(
            enabled,
            localizedReason: l10n.securityBiometricToggleReason,
          ),
        ),
        hasAccountActions: _model.hasAccountActions,
        currentPasswordController: _currentPasswordController,
        newPasswordController: _newPasswordController,
        onPasswordChanged: _model.clearPasswordFailure,
        isChangingPassword: _model.isChangingPassword,
        isPasswordRateLimited: _model.isPasswordRateLimited,
        passwordFailure: _model.passwordFailure,
        onUpdatePassword: () => unawaited(_confirmAndUpdatePassword()),
        sessions: _model.sessions.toList(growable: false),
        isLoadingSessions: _model.isLoadingSessions,
        sessionsFailure: _model.sessionsFailure,
        revokingSessionId: _model.revokingSessionId,
        isRevokingOthers: _model.isRevokingOthers,
        onRetrySessions: () => unawaited(_model.loadSessions()),
        onRevokeSession: (session) =>
            unawaited(_confirmAndRevokeSession(session)),
        onRevokeOtherSessions: () =>
            unawaited(_confirmAndRevokeOtherSessions()),
      ),
    );
  }
}
