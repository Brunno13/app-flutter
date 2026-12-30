import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/features/home/presentation/viewmodels/home_view_model.dart';
import 'package:app_flutter/features/home/presentation/views/home_view.dart';
import 'package:app_flutter/features/home/presentation/widgets/home_widget_registry.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/feature_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Stateful page binding the session-scoped [HomeViewModel] to [HomeView].
class HomePage extends StatefulWidget {
  const HomePage({
    required this.userName,
    required this.viewModel,
    this.avatarBytes,
    this.avatarRevision = 0,
    this.installedVersion,
    this.rendererRegistry,
    this.onOpenWidget,
    this.onCatalogInvalidated,
    this.onOpenProfile,
    this.onExploreMenu,
    this.refreshCatalogOnMount = false,
    this.onOpenStore,
    super.key,
  });

  final String userName;
  final HomeViewModel viewModel;
  final Uint8List? avatarBytes;
  final int avatarRevision;
  final AppVersion? installedVersion;
  final HomeWidgetRendererRegistry? rendererRegistry;
  final Future<void> Function(HomeWidget widget)? onOpenWidget;
  final VoidCallback? onCatalogInvalidated;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onExploreMenu;
  final bool refreshCatalogOnMount;
  final VoidCallback? onOpenStore;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.viewModel.load(unified: widget.refreshCatalogOnMount));
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      unawaited(widget.viewModel.load(unified: widget.refreshCatalogOnMount));
    }
  }

  bool _opening = false;

  Future<void> _openWidget(HomeWidget summary) async {
    final handler = widget.onOpenWidget;
    if (_opening || handler == null) return;
    final model = widget.viewModel;
    _opening = true;
    try {
      await handler(summary);
    } on HomeFeatureDisabledFailure {
      await _showAccessUnavailable(model, disabled: true);
    } on HomeFeatureAccessDeniedFailure {
      await _showAccessUnavailable(model, disabled: false);
    } on Exception {
      if (mounted && identical(widget.viewModel, model)) {
        showDsSnackBar(
          context,
          message: AppLocalizations.of(context)!.profileUnexpected,
        );
      }
    } finally {
      _opening = false;
    }
  }

  Future<void> _showAccessUnavailable(
    HomeViewModel model, {
    required bool disabled,
  }) async {
    if (!mounted || !identical(widget.viewModel, model)) return;
    unawaited(model.invalidateAndReload());
    widget.onCatalogInvalidated?.call();
    await showFeatureAccessFailure(context, disabled: disabled);
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.viewModel;
    return Observer(
      builder: (_) => HomeView(
        userName: widget.userName,
        feed: model.feed,
        isLoading: model.isLoading,
        failure: model.feed == null || model.showInlineFailure
            ? model.failure
            : null,
        avatarBytes: widget.avatarBytes,
        avatarRevision: widget.avatarRevision,
        retryingFeatureIds: Set<String>.unmodifiable(model.retryingFeatureIds),
        widgetErrors: Map<String, HomeFailure>.unmodifiable(model.widgetErrors),
        installedVersion: widget.installedVersion,
        rendererRegistry: widget.rendererRegistry,
        onRetry: () => unawaited(
          model.load(
            forceRefresh: true,
            reportFailureWhenCached: true,
            unified: true,
          ),
        ),
        onRefresh: () => model.load(
          forceRefresh: true,
          reportFailureWhenCached: true,
          unified: true,
        ),
        onDismissFailure: model.dismissFailure,
        onRetryWidget: (featureId) => unawaited(model.retryWidget(featureId)),
        onOpenWidget: widget.onOpenWidget == null
            ? null
            : (summary) => unawaited(_openWidget(summary)),
        onOpenProfile: widget.onOpenProfile,
        onExploreMenu: widget.onExploreMenu,
        onOpenStore: widget.onOpenStore,
      ),
    );
  }
}
