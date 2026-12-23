import 'dart:async';

import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/features/security/presentation/views/security_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Owns exactly one ViewModel for the lifetime of this route and refreshes
/// device biometric availability when returning from system settings.
class SecurityPage extends StatefulWidget {
  const SecurityPage({required this.createViewModel, super.key});

  final SecurityViewModel Function() createViewModel;

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage>
    with WidgetsBindingObserver {
  late final SecurityViewModel _model;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Created once for the route lifetime; initState always runs before
    // dispose, so the factory result is always available to release.
    _model = widget.createViewModel();
    unawaited(_model.load());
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
    _model.dispose();
    super.dispose();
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
      ),
    );
  }
}
