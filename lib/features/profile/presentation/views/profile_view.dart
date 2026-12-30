import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Profile screen view styled with the Unified Mobile Design System
/// (Doop Flow 2 — `App · Perfil`).
///
/// The screen is read-only by design: name and photo editing lives on the
/// edit profile screen, and a profile that cannot be read falls back silently.
class ProfileView extends StatelessWidget {
  const ProfileView({
    required this.profile,
    required this.avatarBytes,
    required this.avatarRevision,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onSignOut,
    required this.onEditProfile,
    required this.onSecurity,
    this.onSync,
    this.pendingSyncModulesCount = 0,
    this.isLoading = false,
    super.key,
  });

  final Profile? profile;
  final Uint8List? avatarBytes;

  /// Revision that invalidated [avatarBytes]; keys the avatar so a
  /// bytes-only photo update is reflected.
  final int avatarRevision;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onSignOut;
  final VoidCallback onEditProfile;
  final VoidCallback onSecurity;
  final VoidCallback? onSync;

  /// Number of distinct modules with pending local changes. Drives both the
  /// warning badge on the `Sincronização` row and the destructive Logout Guard.
  final int pendingSyncModulesCount;

  /// Shows a structural [DsSkeleton] placeholder while the initial profile
  /// read is in flight (Doop frame `App · Perfil — Loading`).
  final bool isLoading;

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final hasPending = pendingSyncModulesCount > 0;
    final confirmed = await showDsConfirmDialog(
      context,
      tone: DsDialogTone.destructive,
      title: l10n.profileSignOutConfirmTitle,
      message: hasPending
          ? l10n.profileSignOutPendingMessage
          : l10n.profileSignOutConfirmMessage,
      confirmLabel: l10n.profileSignOut,
      cancelLabel: l10n.dialogCancel,
    );
    if (confirmed) onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.dsColors;
    final typography = context.dsTypography;
    final layout = context.dsLayout;
    final current = profile;

    if (isLoading && current == null) {
      return Semantics(
        label: l10n.profileLoading,
        child: AppContent.account(
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: layout.gapSm,
                  bottom: layout.gapXs,
                ),
                child: Column(
                  children: [
                    DsSkeleton(
                      variant: DsSkeletonVariant.rect,
                      width: DsSizes.avatarXxl,
                      height: DsSizes.avatarXxl,
                      borderRadius: BorderRadius.circular(DsRadius.full),
                    ),
                    SizedBox(height: layout.gapMd),
                    const DsSkeleton(
                      variant: DsSkeletonVariant.rect,
                      width: 140,
                      height: 20,
                    ),
                    SizedBox(height: layout.gapSm),
                    const DsSkeleton(
                      variant: DsSkeletonVariant.rect,
                      width: 184,
                      height: 14,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.s5),
              DsCard(
                padding: EdgeInsets.zero,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 3; i++) ...[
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
              const SizedBox(height: DsSpacing.s5),
              const DsSkeleton(variant: DsSkeletonVariant.card),
              const SizedBox(height: DsSpacing.s5 + DsSpacing.s2),
              DsSkeleton(
                variant: DsSkeletonVariant.rect,
                height: layout.controlMd,
              ),
            ],
          ),
        ),
      );
    }

    return AppContent.account(
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(top: layout.gapSm, bottom: layout.gapXs),
            child: Column(
              children: [
                DsAvatar(
                  semanticLabel: l10n.profileAvatar,
                  size: DsAvatarSize.xxl,
                  tone: DsAvatarTone.primary,
                  initials: DsAvatar.initialsFrom(current?.name),
                  imageBytes: avatarBytes,
                  imageRevision: avatarRevision,
                ),
                SizedBox(height: layout.gapMd),
                Text(
                  current?.name ?? '',
                  textAlign: TextAlign.center,
                  style: typography.titleLg.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: DsSpacing.half),
                Text(
                  current?.email ?? '',
                  textAlign: TextAlign.center,
                  style: typography.bodySm.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.s5),
          DsCard(
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DsListItem.navigation(
                  leading: const DsIconBox(icon: Icons.edit_outlined),
                  title: l10n.profileEditProfileData,
                  onTap: onEditProfile,
                ),
                DsDivider(
                  variant: DsDividerVariant.inset,
                  insetIndent: layout.dividerInsetLeading,
                ),
                DsListItem.navigation(
                  leading: const DsIconBox(icon: Icons.sync_rounded),
                  title: l10n.profileSync,
                  badge: pendingSyncModulesCount > 0
                      ? DsBadge.pill(
                          label: l10n.profileSyncPendingCount(
                            pendingSyncModulesCount,
                          ),
                          tone: DsBadgeTone.warning,
                          horizontalPadding: 9,
                          fontWeight: FontWeight.w500,
                        )
                      : null,
                  onTap: onSync,
                ),
                DsDivider(
                  variant: DsDividerVariant.inset,
                  insetIndent: layout.dividerInsetLeading,
                ),
                DsListItem.navigation(
                  leading: const DsIconBox(icon: Icons.shield_outlined),
                  title: l10n.profileSecuritySessions,
                  onTap: onSecurity,
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.s5),
          DsCard(
            variant: DsCardVariant.outlined,
            title: l10n.profileAppTheme,
            subtitle: l10n.profileAppThemeSubtitle,
            child: Padding(
              padding: const EdgeInsets.only(top: DsSpacing.s1),
              child: DsTabs<ThemeMode>(
                variant: DsTabsVariant.segmented,
                selectedValue: themeMode,
                items: [
                  DsTabItem(
                    value: ThemeMode.light,
                    label: l10n.profileThemeLight,
                  ),
                  DsTabItem(
                    value: ThemeMode.dark,
                    label: l10n.profileThemeDark,
                  ),
                  DsTabItem(
                    value: ThemeMode.system,
                    label: l10n.profileThemeAuto,
                  ),
                ],
                onChanged: onThemeChanged,
              ),
            ),
          ),
          const SizedBox(height: DsSpacing.s5 + DsSpacing.s2),
          DsButton(
            label: l10n.profileSignOut,
            variant: DsButtonVariant.destructive,
            fullWidth: true,
            onPressed: () => unawaited(_confirmSignOut(context)),
          ),
        ],
      ),
    );
  }
}
