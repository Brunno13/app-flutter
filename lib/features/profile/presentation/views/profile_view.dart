import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/settings_card.dart';
import 'package:flutter/material.dart';

/// Profile screen view: renders the state passed by its page and forwards
/// actions. It owns no view-model and never imports Data.
///
/// The screen is read-only by design: name and photo editing lives on the
/// edit profile screen, and a profile that cannot be read or displayed
/// falls back silently — default avatar and blank name — without any error
/// guidance here.
class ProfileView extends StatelessWidget {
  const ProfileView({
    required this.profile,
    required this.avatarBytes,
    required this.avatarRevision,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onSignOut,
    required this.onEditProfile,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final current = profile;
    return AppContent(
      narrow: true,
      centered: false,
      builder: (context, metrics) {
        final arrow = Icon(
          Icons.chevron_right_rounded,
          color: colors.onSurfaceVariant,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Semantics(
                label: l10n.profileAvatar,
                child: CircleAvatar(
                  key: ValueKey<int>(avatarRevision),
                  radius: metrics.avatarRadius,
                  backgroundImage: avatarBytes == null
                      ? null
                      : MemoryImage(avatarBytes!),
                  child: avatarBytes == null
                      ? Icon(
                          Icons.person,
                          size: metrics.avatarRadius,
                          color: colors.onSurfaceVariant,
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(height: metrics.gap + AppLayout.xs),
            // Silent fallback: an unreadable name renders blank instead of
            // guidance; errors belong to the edit profile screen.
            Text(
              current?.name ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppLayout.sm),
            Text(
              current?.email ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: metrics.sectionGap),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: metrics.gap,
              children: [
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onEditProfile,
                    borderRadius: AppLayout.radius,
                    child: SettingsCard(
                      metrics: metrics,
                      icon: const Icon(Icons.edit_outlined),
                      title: l10n.profileEditProfileData,
                      trailing: arrow,
                      enabled: true,
                    ),
                  ),
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: const Icon(Icons.security),
                  title: l10n.profileSecuritySessions,
                  trailing: arrow,
                  enabled: false,
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: const Icon(Icons.dark_mode_outlined),
                  title: l10n.profileAppTheme,
                  child: ChoiceButtons<ThemeMode>(
                    choices: {
                      ThemeMode.light: l10n.profileThemeLight,
                      ThemeMode.dark: l10n.profileThemeDark,
                      ThemeMode.system: l10n.profileThemeAuto,
                    },
                    value: themeMode,
                    onChanged: onThemeChanged,
                  ),
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: Icon(Icons.wifi, color: colors.tertiary),
                  title: l10n.profileOfflineMode,
                  subtitle: l10n.profileOfflineSubtitle,
                  trailing: const SizedBox(
                    width: AppLayout.switchWidth,
                    child: FittedBox(
                      child: Switch(value: false, onChanged: null),
                    ),
                  ),
                  enabled: false,
                ),
                ElevatedButton(
                  onPressed: onSignOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  child: Text(l10n.profileSignOut),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
