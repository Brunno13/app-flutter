import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/features/home/domain/errors/home_failure.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/features/home/presentation/widgets/home_widget_registry.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/feature_badge_style.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:app_flutter/shared/presentation/feature_dialogs.dart';
import 'package:app_flutter/shared/presentation/service_unavailable_alert.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Returns `true` when [failure] indicates the backend service did not respond.
bool isHomeServiceUnavailableFailure(HomeFailure? failure) =>
    failure is HomeUnavailableFailure || failure is HomeTimedOutFailure;

/// Maps a [HomeFailure] onto localized user guidance without leaking raw
/// transport details.
String describeHomeFailure(AppLocalizations l10n, HomeFailure? failure) {
  if (failure == null) return '';
  if (failure is HomeRateLimitedFailure) {
    final wait = failure.retryAfter;
    if (wait != null && wait > Duration.zero) {
      return l10n.featureRateLimitedSeconds(
        (wait.inMilliseconds / 1000).ceil().clamp(1, 3600),
      );
    }
    return l10n.featureRateLimited;
  }
  if (failure is HomeUnauthorizedFailure) return l10n.profileSessionExpired;
  if (isHomeServiceUnavailableFailure(failure)) {
    return l10n.serviceUnavailableMessage;
  }
  if (failure is HomeCancelledFailure) return l10n.profileCancelled;
  return l10n.profileUnexpected;
}

String _formatHeaderDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  String formatted;
  try {
    formatted = DateFormat.MMMMEEEEd(locale).format(date);
  } on Object {
    formatted = DateFormat.yMd().format(date);
  }
  if (formatted.isEmpty) return formatted;
  return '${formatted[0].toUpperCase()}${formatted.substring(1)}';
}

/// Home screen view matching Doop Flow 2 Layout `H1` (`SaDw7i7nuE`,
/// `escLsVZwcW`, `MZ_w-fkPXi`, `GqWteVoWS_`, `sAmIrbnAwM`, `TDH3HhOAxF`).
class HomeView extends StatefulWidget {
  const HomeView({
    required this.userName,
    this.feed,
    this.isLoading = false,
    this.failure,
    this.avatarBytes,
    this.avatarRevision = 0,
    this.retryingFeatureIds = const {},
    this.widgetErrors = const {},
    this.installedVersion,
    this.rendererRegistry,
    this.onRetry,
    this.onRefresh,
    this.onDismissFailure,
    this.onRetryWidget,
    this.onOpenWidget,
    this.onOpenProfile,
    this.onExploreMenu,
    this.onOpenStore,
    this.now,
    super.key,
  });

  final String userName;
  final HomeFeed? feed;
  final bool isLoading;
  final HomeFailure? failure;
  final Uint8List? avatarBytes;
  final int avatarRevision;
  final Set<String> retryingFeatureIds;
  final Map<String, HomeFailure> widgetErrors;
  final AppVersion? installedVersion;
  final HomeWidgetRendererRegistry? rendererRegistry;
  final VoidCallback? onRetry;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onDismissFailure;
  final ValueChanged<String>? onRetryWidget;
  final ValueChanged<HomeWidget>? onOpenWidget;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onExploreMenu;
  final VoidCallback? onOpenStore;
  final DateTime? now;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final GlobalKey<RefreshIndicatorState> _refreshKey =
      GlobalKey<RefreshIndicatorState>();

  void _handleInlineRetry() {
    final refreshState = _refreshKey.currentState;
    if (refreshState != null && widget.onRefresh != null) {
      unawaited(refreshState.show());
      return;
    }
    widget.onRetry?.call();
  }

  void _handleWidgetAction(BuildContext context, HomeWidget item) {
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
    widget.onOpenWidget?.call(item);
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final dateText = _formatHeaderDate(context, widget.now ?? DateTime.now());

    final avatar = DsAvatar(
      semanticLabel: l10n.profileAvatar,
      size: DsAvatarSize.sm,
      tone: DsAvatarTone.primary,
      initials: DsAvatar.initialsFrom(widget.userName),
      imageBytes: widget.avatarBytes,
      imageRevision: widget.avatarRevision,
    );

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateText,
                style: typography.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: DsSpacing.half),
              Text(
                l10n.homeGreeting(widget.userName),
                style: typography.headlineMd.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: DsSpacing.s3),
        Semantics(
          button: widget.onOpenProfile != null,
          excludeSemantics: true,
          onTap: widget.onOpenProfile,
          label: l10n.homeOpenProfile,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: widget.onOpenProfile,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: context.dsLayout.touchTargetMin,
                height: context.dsLayout.touchTargetMin,
                child: Align(alignment: Alignment.centerRight, child: avatar),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingView(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.dsLayout;

    Widget bar(double width, double height, {BorderRadius? radius}) =>
        DsSkeleton(
          width: width,
          height: height,
          variant: DsSkeletonVariant.rect,
          useDividerColor: true,
          borderRadius: radius ?? BorderRadius.circular(DsRadius.xs),
        );

    return Semantics(
      label: l10n.homeLoading,
      child: AppContent(
        centered: false,
        useScreenMargin: true,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(136, 12),
                        const SizedBox(height: 6),
                        bar(118, 24),
                      ],
                    ),
                  ),
                  bar(
                    DsSizes.avatarSm,
                    DsSizes.avatarSm,
                    radius: BorderRadius.circular(DsRadius.full),
                  ),
                ],
              ),
            ),
            SizedBox(height: layout.gapLg),
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: bar(64, 12),
                ),
              ),
            ),
            SizedBox(height: layout.gapMd),
            const DsFeatureWidgetCard(
              title: '',
              state: DsFeatureWidgetState.loading,
            ),
            SizedBox(height: layout.gapMd),
            const DsFeatureWidgetCard(
              title: '',
              state: DsFeatureWidgetState.loading,
            ),
            SizedBox(height: layout.gapMd),
            const DsFeatureWidgetCard(
              title: '',
              state: DsFeatureWidgetState.loading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWidgetBody(BuildContext context, HomeWidget item) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;

    final builder = widget.rendererRegistry?.lookup(item);
    if (builder != null && item.summary != null) {
      return builder(context, item);
    }

    if (item.summary == null) {
      return Text(
        l10n.homeWidgetNoData,
        style: typography.bodySm.copyWith(color: colors.textSecondary),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.homeWidgetSummaryFallback,
            style: typography.bodySm.copyWith(color: colors.textSecondary),
          ),
        ),
        if (item.badgeCount != null) ...[
          const SizedBox(width: DsSpacing.s2),
          DsBadge(
            label: '${item.badgeCount}',
            tone: dsToneForFeatureBadge(item.badgeTone),
          ),
        ],
      ],
    );
  }

  Widget _buildWidgetCard(BuildContext context, HomeWidget item) {
    final l10n = AppLocalizations.of(context)!;
    final isRetrying = widget.retryingFeatureIds.contains(item.featureId);
    final widgetError = widget.widgetErrors[item.featureId];
    final isUnavailable =
        item.status == HomeWidgetStatus.unavailable || widgetError != null;

    if (isRetrying) {
      return DsFeatureWidgetCard(
        title: item.title,
        state: DsFeatureWidgetState.loading,
        loadingLabel: l10n.homeLoading,
      );
    }

    if (isUnavailable) {
      final errorText = widgetError != null
          ? describeHomeFailure(l10n, widgetError)
          : l10n.homeWidgetErrorMessage;
      return DsFeatureWidgetCard(
        title: item.title,
        icon: dsFeatureIconForSlug(item.icon),
        state: DsFeatureWidgetState.error,
        errorMessage: errorText,
        retryLabel: l10n.homeWidgetRetry,
        onRetry: widget.onRetryWidget == null
            ? null
            : () => widget.onRetryWidget!(item.featureId),
      );
    }

    return DsFeatureWidgetCard(
      title: item.title,
      icon: dsFeatureIconForSlug(item.icon),
      actionLabel: item.actionLabel,
      onAction:
          widget.onOpenWidget == null &&
              !item.requiresUpdate(widget.installedVersion)
          ? null
          : () => _handleWidgetAction(context, item),
      body: _buildWidgetBody(context, item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.dsLayout;

    if (widget.isLoading && widget.feed == null) {
      return _buildLoadingView(context);
    }

    if (widget.failure != null && widget.feed == null) {
      return AppContent(
        builder: (context, _) => DsErrorState(
          icon: Icons.wifi_off_rounded,
          title: l10n.homeLoadErrorTitle,
          description: describeHomeFailure(l10n, widget.failure),
          code: 'ERR_LOAD_HOME',
          actions: DsButton(
            label: l10n.profileRetry,
            variant: DsButtonVariant.primary,
            fullWidth: true,
            onPressed: widget.onRetry,
          ),
        ),
      );
    }

    final widgets = widget.feed?.widgets ?? const <HomeWidget>[];
    final canRetryInline = widget.onRefresh != null || widget.onRetry != null;
    return AppContent(
      useScreenMargin: true,
      onRefresh: widget.onRefresh,
      refreshIndicatorKey: _refreshKey,
      headerBuilder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          SizedBox(height: widgets.isEmpty ? DsSpacing.s5 : layout.gapLg),
          if (widgets.isNotEmpty) ...[
            DsSectionHeader.label(title: l10n.homeSummarySection),
            SizedBox(height: layout.gapMd),
          ],
        ],
      ),
      builder: (context, _) {
        final children = <Widget>[
          if (widget.failure != null) ...[
            if (isHomeServiceUnavailableFailure(widget.failure))
              buildServiceUnavailableAlert(
                context,
                onRetry: canRetryInline ? _handleInlineRetry : null,
                onDismiss: widget.onDismissFailure,
              )
            else
              DsAlert(
                tone: DsAlertTone.error,
                title: l10n.homeLoadErrorTitle,
                message: describeHomeFailure(l10n, widget.failure),
                actionLabel: canRetryInline ? l10n.actionTryAgain : null,
                onAction: canRetryInline ? _handleInlineRetry : null,
                onDismiss: widget.onDismissFailure,
                dismissTooltip: l10n.actionClose,
              ),
            SizedBox(height: layout.gapLg),
          ],
        ];

        if (widgets.isEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.s6),
              child: DsCard(
                padding: EdgeInsets.zero,
                child: DsEmptyState(
                  icon: Icons.inbox_outlined,
                  title: l10n.homeEmptyTitle,
                  description: l10n.homeEmptyDescription,
                  actions: widget.onExploreMenu == null
                      ? null
                      : DsButton(
                          label: l10n.homeExploreMenu,
                          variant: DsButtonVariant.primary,
                          fullWidth: true,
                          onPressed: widget.onExploreMenu,
                        ),
                ),
              ),
            ),
          );
        } else {
          for (var i = 0; i < widgets.length; i++) {
            if (i > 0) children.add(SizedBox(height: layout.gapMd));
            children.add(_buildWidgetCard(context, widgets[i]));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }
}
