import 'package:app_flutter/features/sync/domain/models/sync_module_snapshot.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Synchronization Center screen matching Doop Flow 4 (`Sincronização`).
///
/// Renders:
/// - Conditional warning [DsAlert] while offline.
/// - Grouped card with the fixed featured `Configurações do app` row first,
///   followed by extensible feature modules without numeric counts.
/// - Full-width primary `Sincronizar tudo` button below the list.
class SyncView extends StatelessWidget {
  const SyncView({
    required this.modules,
    required this.isOffline,
    required this.isBatchSyncing,
    required this.onSyncModule,
    required this.onSyncAll,
    this.onRefresh,
    super.key,
  });

  final List<SyncModuleSnapshot> modules;
  final bool isOffline;
  final bool isBatchSyncing;
  final ValueChanged<String> onSyncModule;
  final VoidCallback onSyncAll;
  final Future<void> Function()? onRefresh;

  String _formatTimestamp(
    BuildContext context,
    AppLocalizations l10n,
    SyncModuleSnapshot item,
    DsSyncItemStatus mappedStatus,
  ) {
    if (mappedStatus == DsSyncItemStatus.error) {
      return l10n.syncErrorRetryHint;
    }
    final syncedAt = item.lastSyncedAt;
    if (syncedAt == null) {
      return l10n.syncNeverSynced;
    }
    final local = syncedAt.toLocal();
    final locale = Localizations.localeOf(context).languageCode;
    final datePattern = locale == 'pt' ? 'dd/MM/yyyy' : 'MM/dd/yyyy';
    final date = DateFormat(datePattern).format(local);
    final time = DateFormat('HH:mm').format(local);
    return l10n.syncLastSyncedAt(date, time);
  }

  DsSyncItemStatus _mapStatus(SyncModuleSnapshot item) {
    if (isOffline) {
      return item.hasPendingChanges
          ? DsSyncItemStatus.offlinePending
          : DsSyncItemStatus.offlineSynced;
    }
    return switch (item.status) {
      SyncItemStatus.synced => DsSyncItemStatus.synced,
      SyncItemStatus.pending => DsSyncItemStatus.pending,
      SyncItemStatus.syncing => DsSyncItemStatus.syncing,
      SyncItemStatus.error => DsSyncItemStatus.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final layout = context.dsLayout;
    final isSyncing =
        isBatchSyncing ||
        modules.any((item) => item.status == SyncItemStatus.syncing);
    final canSyncAll = !isOffline && !isSyncing && modules.isNotEmpty;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: DsAppBar(title: l10n.syncTitle),
      body: AppContent.account(
        onRefresh: onRefresh,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isOffline) ...[
              DsAlert(
                tone: DsAlertTone.warning,
                title: l10n.syncOfflineTitle,
                message: l10n.syncOfflineMessage,
              ),
              SizedBox(height: layout.gapLg),
            ],
            Padding(
              padding: const EdgeInsetsDirectional.only(start: DsSpacing.half),
              child: DsSectionHeader(
                title: l10n.syncSectionTitle,
                subtitle: isOffline
                    ? l10n.syncSectionSubtitleOffline
                    : l10n.syncSectionSubtitleOnline,
              ),
            ),
            SizedBox(height: layout.gapLg),
            if (modules.isNotEmpty) ...[
              DsCard(
                padding: EdgeInsets.zero,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < modules.length; i++) ...[
                      if (i > 0)
                        DsDivider(
                          variant: DsDividerVariant.inset,
                          insetIndent: layout.dividerInsetLeading,
                        ),
                      _buildRow(context, l10n, modules[i]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.s5),
            ],
            DsButton(
              label: isSyncing && !isOffline
                  ? l10n.syncStatusSyncing
                  : l10n.syncActionAll,
              variant: DsButtonVariant.primary,
              fullWidth: true,
              isLoading: isSyncing && !isOffline,
              onPressed: canSyncAll ? onSyncAll : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    AppLocalizations l10n,
    SyncModuleSnapshot item,
  ) {
    final isAppConfig = item.id == appConfigSyncModuleId;
    final title =
        item.title ?? (isAppConfig ? l10n.syncAppConfigTitle : item.id);
    final scope = item.scope ?? (isAppConfig ? l10n.syncAppConfigScope : null);
    final status = _mapStatus(item);
    return DsSyncItem(
      title: title,
      scope: scope,
      iconSlug: item.iconSlug,
      featured: item.featured,
      status: status,
      featuredLabel: l10n.syncBadgeFeatured,
      pendingLabel: l10n.syncBadgePending,
      errorLabel: l10n.syncBadgeError,
      syncingLabel: l10n.syncStatusSyncing,
      timestamp: _formatTimestamp(context, l10n, item, status),
      onTap: isOffline || isBatchSyncing ? null : () => onSyncModule(item.id),
    );
  }
}
