import 'dart:async';

import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/features/menu/presentation/viewmodels/menu_view_model.dart';
import 'package:app_flutter/features/menu/presentation/views/menu_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/feature_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

/// Stateful page binding the session-scoped [MenuViewModel] to [MenuView].
class MenuPage extends StatefulWidget {
  const MenuPage({
    required this.viewModel,
    this.installedVersion,
    this.onOpenFeature,
    this.onOpenStore,
    this.onCatalogInvalidated,
    this.refreshOnMount = true,
    super.key,
  });

  final MenuViewModel viewModel;
  final AppVersion? installedVersion;

  /// Optional callback invoked when the user taps an available feature entry.
  ///
  /// Throw a typed feature denial when a module rejects the entry. A module
  /// that opened a route closes it before returning the failure to this page.
  final Future<void> Function(MenuItem item)? onOpenFeature;
  final VoidCallback? onOpenStore;
  final VoidCallback? onCatalogInvalidated;
  final bool refreshOnMount;

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  @override
  void initState() {
    super.initState();
    _loadInitialCatalog();
  }

  @override
  void didUpdateWidget(covariant MenuPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      _loadInitialCatalog();
    }
  }

  void _loadInitialCatalog() {
    if (widget.refreshOnMount || widget.viewModel.catalog == null) {
      unawaited(widget.viewModel.load());
    }
  }

  bool _opening = false;

  Future<void> _handleOpenFeature(MenuItem item) async {
    if (_opening) return;
    final handler = widget.onOpenFeature;
    if (handler == null) {
      showDsSnackBar(
        context,
        message: AppLocalizations.of(context)!.featureModuleUnavailable,
      );
      return;
    }
    final model = widget.viewModel;
    _opening = true;
    try {
      await handler(item);
    } on MenuFeatureDisabledFailure {
      await _showAccessUnavailable(model, disabled: true);
    } on MenuFeatureAccessDeniedFailure {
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
    MenuViewModel model, {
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
      builder: (_) => MenuView(
        catalog: model.catalog,
        filteredGroups: model.filteredGroups,
        isLoading: model.isLoading,
        failure: model.catalog == null || model.showInlineFailure
            ? model.failure
            : null,
        searchQuery: model.searchQuery,
        installedVersion: widget.installedVersion,
        onSearchChanged: model.setSearchQuery,
        onClearSearch: model.clearSearch,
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
        onOpenFeature: (item) => unawaited(_handleOpenFeature(item)),
        onOpenStore: widget.onOpenStore,
      ),
    );
  }
}
