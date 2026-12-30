import 'dart:async';

import 'package:app_flutter/features/menu/domain/errors/menu_failure.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/feature_badge_style.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/feature_dialogs.dart';
import 'package:app_flutter/shared/presentation/service_unavailable_alert.dart';
import 'package:flutter/material.dart';

/// Returns `true` when [failure] indicates the backend service did not respond.
bool isMenuServiceUnavailableFailure(MenuFailure? failure) =>
    failure is MenuUnavailableFailure || failure is MenuTimedOutFailure;

/// Maps a [MenuFailure] onto localized user guidance without leaking raw
/// transport details.
String describeMenuFailure(AppLocalizations l10n, MenuFailure? failure) {
  if (failure == null) return '';
  if (failure is MenuRateLimitedFailure) {
    final wait = failure.retryAfter;
    if (wait != null && wait > Duration.zero) {
      return l10n.featureRateLimitedSeconds(
        (wait.inMilliseconds / 1000).ceil().clamp(1, 3600),
      );
    }
    return l10n.featureRateLimited;
  }
  if (failure is MenuUnauthorizedFailure) return l10n.profileSessionExpired;
  if (failure is MenuFeatureDisabledFailure) {
    return l10n.featureDisabledMessage;
  }
  if (failure is MenuFeatureAccessDeniedFailure) {
    return l10n.featureAccessDeniedMessage;
  }
  if (isMenuServiceUnavailableFailure(failure)) {
    return l10n.serviceUnavailableMessage;
  }
  if (failure is MenuCancelledFailure) return l10n.profileCancelled;
  return l10n.profileUnexpected;
}

/// Dynamic Menu screen view matching Doop Flow 2 Layout `M2` (`tJfB6-9YdN`,
/// `dJ5xMDiW_U`, `XJ0VX1wPQY`, `9q4vegdFMl`, `AZYaQ9cA6A`, `YbNFRViI-t`).
class MenuView extends StatefulWidget {
  const MenuView({
    required this.catalog,
    required this.filteredGroups,
    required this.isLoading,
    required this.failure,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onRetry,
    required this.onRefresh,
    this.onDismissFailure,
    this.installedVersion,
    this.onOpenFeature,
    this.onOpenStore,
    super.key,
  });

  final MenuCatalog? catalog;
  final List<MenuGroup> filteredGroups;
  final bool isLoading;
  final MenuFailure? failure;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback? onDismissFailure;
  final AppVersion? installedVersion;
  final ValueChanged<MenuItem>? onOpenFeature;
  final VoidCallback? onOpenStore;

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  late final TextEditingController _searchController;
  final GlobalKey<RefreshIndicatorState> _refreshKey =
      GlobalKey<RefreshIndicatorState>();

  void _handleInlineRetry() {
    final refreshState = _refreshKey.currentState;
    if (refreshState != null) {
      unawaited(refreshState.show());
      return;
    }
    widget.onRetry();
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant MenuView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.searchQuery) {
      _searchController.value = TextEditingValue(
        text: widget.searchQuery,
        selection: TextSelection.collapsed(offset: widget.searchQuery.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleItemTap(BuildContext context, MenuItem item) {
    final l10n = AppLocalizations.of(context)!;
    if (item.requiresUpdate(widget.installedVersion)) {
      unawaited(
        showFeatureUpdateRequiredDialog(
          context,
          title: l10n.featureUpdateRequiredTitle,
          message: l10n.featureUpdateRequiredMessage,
          acknowledgeLabel: l10n.featureDialogAcknowledge,
          cancelLabel: widget.onOpenStore == null
              ? null
              : l10n.featureUpdateNotNow,
          updateLabel: widget.onOpenStore == null
              ? null
              : l10n.featureUpdateAction,
          onUpdate: widget.onOpenStore,
        ),
      );
      return;
    }
    widget.onOpenFeature?.call(item);
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.menuTitle,
          style: typography.headlineMd.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: DsSpacing.half),
        Text(
          l10n.menuSubtitle,
          style: typography.bodySm.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    final layout = context.dsLayout;

    Widget sectionSkeleton(double labelWidth, int rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: DsSkeleton(
            width: labelWidth,
            height: 12,
            variant: DsSkeletonVariant.rect,
            useDividerColor: true,
            borderRadius: BorderRadius.circular(DsRadius.xs),
          ),
        ),
        SizedBox(height: layout.gapSm),
        DsCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < rows; i++) ...[
                if (i > 0)
                  DsDivider(
                    variant: DsDividerVariant.inset,
                    insetIndent: layout.dividerInsetLeading,
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: layout.gapXs,
                    horizontal: layout.insetLg,
                  ),
                  child: const DsSkeleton(variant: DsSkeletonVariant.row),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionSkeleton(76, 3),
        SizedBox(height: layout.gapLg),
        sectionSkeleton(94, 2),
      ],
    );
  }

  Widget _buildGroupSection(BuildContext context, MenuGroup group) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.dsLayout;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsSectionHeader.label(title: group.title),
        const SizedBox(height: 6),
        DsCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < group.items.length; i++) ...[
                if (i > 0)
                  DsDivider(
                    variant: DsDividerVariant.inset,
                    insetIndent: layout.dividerInsetLeading,
                  ),
                _buildMenuItemRow(context, l10n, group.items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItemRow(
    BuildContext context,
    AppLocalizations l10n,
    MenuItem item,
  ) {
    final needsUpdate = item.requiresUpdate(widget.installedVersion);
    final tone = dsToneForFeatureBadge(item.badgeTone);
    final String? badge = needsUpdate
        ? l10n.menuUpdateBadge
        : item.badgeCount?.toString();

    return DsListItem.navigation(
      leading: DsIconBox(icon: dsFeatureIconForSlug(item.icon)),
      title: item.title,
      subtitle: item.description,
      badge: badge == null
          ? null
          : needsUpdate || tone != DsBadgeTone.success
          ? DsBadge.pill(
              label: badge,
              tone: needsUpdate ? DsBadgeTone.neutral : tone,
            )
          : DsBadge(label: badge, tone: tone),
      onTap: () => _handleItemTap(context, item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.dsLayout;
    final showLoading = widget.isLoading && widget.catalog == null;
    final showError = widget.failure != null && widget.catalog == null;
    final hasSearch = widget.searchQuery.trim().isNotEmpty;

    final bodyContent = AppContent(
      useScreenMargin: true,
      onRefresh: showLoading ? null : widget.onRefresh,
      refreshIndicatorKey: _refreshKey,
      headerBuilder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          SizedBox(height: layout.gapLg),
          DsSearchInput(
            placeholder: l10n.menuSearchPlaceholder,
            controller: _searchController,
            enabled: !showLoading,
            clearTooltip: l10n.actionClear,
            onChanged: widget.onSearchChanged,
            onClear: widget.onClearSearch,
          ),
          SizedBox(height: layout.gapLg),
        ],
      ),
      builder: (context, _) {
        final children = <Widget>[
          if (widget.failure != null && !showError) ...[
            if (isMenuServiceUnavailableFailure(widget.failure))
              buildServiceUnavailableAlert(
                context,
                onRetry: _handleInlineRetry,
                onDismiss: widget.onDismissFailure,
              )
            else
              DsAlert(
                tone: DsAlertTone.error,
                title: l10n.menuLoadErrorTitle,
                message: describeMenuFailure(l10n, widget.failure),
                actionLabel: l10n.actionTryAgain,
                onAction: _handleInlineRetry,
                onDismiss: widget.onDismissFailure,
                dismissTooltip: l10n.actionClose,
              ),
            SizedBox(height: layout.gapLg),
          ],
        ];

        if (showLoading) {
          children.add(_buildLoadingSkeleton(context));
        } else if (showError) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.s8),
              child: DsErrorState(
                title: l10n.menuLoadErrorTitle,
                description: describeMenuFailure(l10n, widget.failure),
                code: 'ERR_LOAD_MENU',
                actions: DsButton(
                  label: l10n.profileRetry,
                  variant: DsButtonVariant.primary,
                  fullWidth: true,
                  onPressed: widget.onRetry,
                ),
              ),
            ),
          );
        } else if (widget.catalog == null || widget.catalog!.groups.isEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.s6),
              child: DsCard(
                padding: EdgeInsets.zero,
                child: DsEmptyState(
                  icon: Icons.widgets_outlined,
                  title: l10n.menuEmptyTitle,
                  description: l10n.menuEmptyDescription,
                ),
              ),
            ),
          );
        } else if (widget.filteredGroups.isEmpty && hasSearch) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.s6),
              child: DsCard(
                padding: EdgeInsets.zero,
                child: DsEmptyState(
                  icon: Icons.search,
                  title: l10n.menuSearchEmptyTitle,
                  description: l10n.menuSearchEmptyDescription(
                    widget.searchQuery.trim(),
                  ),
                  actions: DsButton(
                    label: l10n.menuClearSearch,
                    variant: DsButtonVariant.outline,
                    fullWidth: true,
                    onPressed: widget.onClearSearch,
                  ),
                ),
              ),
            ),
          );
        } else {
          for (var i = 0; i < widget.filteredGroups.length; i++) {
            if (i > 0) children.add(SizedBox(height: layout.gapLg));
            children.add(_buildGroupSection(context, widget.filteredGroups[i]));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );

    if (showLoading) {
      return Semantics(label: l10n.menuLoading, child: bodyContent);
    }
    return bodyContent;
  }
}
