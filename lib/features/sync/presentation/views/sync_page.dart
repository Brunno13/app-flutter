import 'dart:async';

import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/features/sync/presentation/viewmodels/sync_view_model.dart';
import 'package:app_flutter/features/sync/presentation/views/sync_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:mobx/mobx.dart';

/// Stateful page binding a factory-scoped [SyncViewModel] to [SyncView].
class SyncPage extends StatefulWidget {
  const SyncPage({required this.createViewModel, super.key});

  final SyncViewModel Function() createViewModel;

  @override
  State<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends State<SyncPage> {
  late SyncViewModel _viewModel;
  ReactionDisposer? _feedbackDisposer;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.createViewModel();
    _bindFeedback();
    unawaited(_viewModel.checkReachability(force: false));
  }

  @override
  void didUpdateWidget(covariant SyncPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.createViewModel != widget.createViewModel) {
      _feedbackDisposer?.call();
      _viewModel.dispose();
      _viewModel = widget.createViewModel();
      _bindFeedback();
      unawaited(_viewModel.checkReachability(force: false));
    }
  }

  void _bindFeedback() {
    _feedbackDisposer = reaction<int>((_) => _viewModel.feedbackId, (_) {
      final effect = _viewModel.feedback;
      if (!mounted || effect == null) return;
      final l10n = AppLocalizations.of(context)!;
      final message = _feedbackMessage(l10n, effect);
      final tone = switch (effect.kind) {
        SyncFeedbackKind.itemSucceeded ||
        SyncFeedbackKind.allSucceeded => DsSnackbarTone.success,
        SyncFeedbackKind.itemFailed => DsSnackbarTone.error,
        SyncFeedbackKind.allPartial => DsSnackbarTone.warning,
      };
      showDsSnackBar(context, message: message, tone: tone);
      _viewModel.clearFeedback();
    });
  }

  static String _feedbackMessage(AppLocalizations l10n, SyncFeedback effect) {
    return switch (effect.kind) {
      SyncFeedbackKind.itemSucceeded =>
        effect.isPrimary
            ? l10n.syncAppConfigSuccessSnackbar
            : l10n.syncItemSuccessSnackbar(
                effect.moduleTitle ?? effect.moduleId ?? '',
              ),
      SyncFeedbackKind.itemFailed =>
        effect.isPrimary
            ? l10n.syncAppConfigErrorSnackbar
            : l10n.syncItemErrorSnackbar(
                effect.moduleTitle ?? effect.moduleId ?? '',
              ),
      SyncFeedbackKind.allSucceeded => l10n.syncAllSuccessSnackbar,
      SyncFeedbackKind.allPartial => l10n.syncAllPartialErrorSnackbar,
    };
  }

  @override
  void dispose() {
    _feedbackDisposer?.call();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) => SyncView(
        modules: List<SyncModuleSnapshot>.unmodifiable(_viewModel.modules),
        isOffline: _viewModel.isOffline,
        isBatchSyncing: _viewModel.isBatchSyncing,
        onSyncModule: (moduleId) => unawaited(_viewModel.syncModule(moduleId)),
        onSyncAll: () => unawaited(_viewModel.syncAll()),
        onRefresh: () => _viewModel.checkReachability(force: true),
      ),
    );
  }
}
