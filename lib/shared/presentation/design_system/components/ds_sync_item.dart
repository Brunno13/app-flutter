import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Visual synchronization state of [DsSyncItem] matching Doop's `SyncItem`
/// component (`c1csuqcgw6`, rev 3).
enum DsSyncItemStatus {
  synced,
  pending,
  syncing,
  error,
  offlineSynced,
  offlinePending,
}

/// Offline-first Synchronization Center list row (`minHeight: 64`).
///
/// Mirrors Doop's `SyncItem` rev 3:
/// - Featured rows (e.g. `Configurações do app`) highlight their leading icon
///   box with `primaryContainer` / `primary` and render the `• Principal` badge.
/// - Pending state is always signaled via the textual [pendingLabel] badge
///   (never numeric counts inside the Synchronization Center).
/// - Offline states preserve the pending badge while disabling taps and
///   muting the trailing sync glyph.
class DsSyncItem extends StatelessWidget {
  const DsSyncItem({
    required this.title,
    required this.timestamp,
    this.status = DsSyncItemStatus.synced,
    this.featured = false,
    this.iconSlug = 'settings',
    this.icon,
    this.scope,
    this.featuredLabel,
    this.pendingLabel,
    this.errorLabel,
    this.syncingLabel,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  final String title;
  final String timestamp;
  final DsSyncItemStatus status;
  final bool featured;
  final String iconSlug;
  final IconData? icon;
  final String? scope;
  final String? featuredLabel;
  final String? pendingLabel;
  final String? errorLabel;
  final String? syncingLabel;
  final VoidCallback? onTap;
  final String? semanticLabel;

  bool get _isOffline =>
      status == DsSyncItemStatus.offlineSynced ||
      status == DsSyncItemStatus.offlinePending;

  bool get _isPending =>
      status == DsSyncItemStatus.pending ||
      status == DsSyncItemStatus.offlinePending;

  bool get _isSyncing => status == DsSyncItemStatus.syncing;

  bool get _isError => status == DsSyncItemStatus.error;

  static Widget _buildStatusBadge(String label, DsBadgeTone tone) => DsBadge(
    label: label,
    tone: tone,
    showDot: true,
    minHeight: 22,
    fontWeight: FontWeight.w500,
    dotOpacity: 0.8,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;

    final resolvedIcon = icon ?? dsFeatureIconForSlug(iconSlug);
    final isInteractive = onTap != null && !_isSyncing && !_isOffline;

    final badges = <Widget>[];
    if (featured && featuredLabel != null && featuredLabel!.isNotEmpty) {
      badges.add(_buildStatusBadge(featuredLabel!, DsBadgeTone.primary));
    }
    if (_isPending && pendingLabel != null && pendingLabel!.isNotEmpty) {
      badges.add(_buildStatusBadge(pendingLabel!, DsBadgeTone.warning));
    }
    if (_isError && errorLabel != null && errorLabel!.isNotEmpty) {
      badges.add(_buildStatusBadge(errorLabel!, DsBadgeTone.error));
    }
    if (_isSyncing && syncingLabel != null && syncingLabel!.isNotEmpty) {
      badges.add(
        Text(
          syncingLabel!,
          style: typography.caption.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    final Color trailingColor = switch (status) {
      DsSyncItemStatus.pending => colors.primary,
      DsSyncItemStatus.error => colors.error,
      DsSyncItemStatus.offlineSynced || DsSyncItemStatus.offlinePending =>
        colors.textDisabled.withValues(alpha: 0.65),
      DsSyncItemStatus.synced ||
      DsSyncItemStatus.syncing => colors.textSecondary,
    };

    final Widget trailing = SizedBox(
      width: DsSizes.iconLg,
      height: DsSizes.iconLg,
      child: Center(
        child: _isSyncing
            ? const DsLoadingIndicator(
                size: DsLoadingSize.sm,
                tone: DsLoadingTone.primary,
              )
            : Icon(
                _isError ? Icons.refresh_rounded : Icons.sync_rounded,
                size: DsSizes.iconCompact,
                color: trailingColor,
              ),
      ),
    );

    final timestampStyle = typography.caption.copyWith(
      color: _isError ? colors.error : colors.textSecondary,
    );
    final timestampText = Text(
      timestamp,
      style: timestampStyle,
      maxLines: _isError ? null : 1,
      softWrap: _isError,
    );

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: layout.insetLg, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final inlineWidth =
                constraints.maxWidth -
                DsSizes.iconBoxSm -
                DsSizes.iconLg -
                2 * layout.gapMd;
            final painter = TextPainter(
              text: TextSpan(text: timestamp, style: timestampStyle),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final below = !_isError && painter.width > inlineWidth;
            painter.dispose();

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DsIconBox(
                      icon: resolvedIcon,
                      tone: featured
                          ? DsIconBoxTone.primary
                          : DsIconBoxTone.neutral,
                      muted: !featured,
                    ),
                    SizedBox(width: layout.gapMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: typography.bodyMd.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (badges.isNotEmpty) ...[
                            const SizedBox(height: DsSpacing.s1),
                            Wrap(
                              spacing: 6,
                              runSpacing: DsSpacing.s1,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: badges,
                            ),
                          ],
                          if (scope != null && scope!.isNotEmpty) ...[
                            const SizedBox(height: DsSpacing.s1),
                            Text(
                              scope!,
                              style: typography.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                          if (!below) ...[
                            const SizedBox(height: DsSpacing.s1),
                            timestampText,
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: layout.gapMd),
                    trailing,
                  ],
                ),
                if (below) ...[
                  const SizedBox(height: DsSpacing.s1),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    primary: false,
                    child: timestampText,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      enabled: isInteractive,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: isInteractive ? onTap : null, child: row),
      ),
    );
  }
}
