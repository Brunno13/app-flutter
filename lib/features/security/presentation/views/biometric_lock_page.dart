import 'dart:async';

import 'package:app_flutter/features/security/presentation/biometric_gate_controller.dart';
import 'package:app_flutter/features/security/presentation/views/biometric_lock_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Cold-start lock page: replaces the private routes while the gate is
/// locked and challenges once when first displayed, after the first frame,
/// when the native prompt can attach to the activity.
class BiometricLockPage extends StatefulWidget {
  const BiometricLockPage({
    required this.controller,
    this.onSignOut,
    super.key,
  });

  final BiometricGateController controller;

  /// Optional host sign-out action so logout outcome warnings can surface
  /// through the application messenger.
  final Future<void> Function()? onSignOut;

  @override
  State<BiometricLockPage> createState() => _BiometricLockPageState();
}

class _BiometricLockPageState extends State<BiometricLockPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (l10n == null) return;
      unawaited(
        widget.controller.unlockOnce(
          localizedReason: l10n.securityBiometricUnlockReason,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context)!;
        return BiometricLockView(
          isUnlocking: controller.isUnlocking,
          isSigningOut: controller.isSigningOut,
          feedback: controller.feedback,
          canRetry: controller.canRetry,
          onRetry: () => unawaited(
            controller.unlock(
              localizedReason: l10n.securityBiometricUnlockReason,
            ),
          ),
          onSignOut: () =>
              unawaited(controller.signOut(action: widget.onSignOut)),
        );
      },
    );
  }
}
