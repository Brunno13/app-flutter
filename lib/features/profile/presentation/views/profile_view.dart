import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/settings_card.dart';
import 'package:flutter/material.dart';

/// Maps a profile failure onto the localized guidance string. Null maps to
/// the empty string so callers can gate on it.
String describeProfileFailure(AppLocalizations l10n, ProfileFailure? failure) {
  return switch (failure) {
    null => '',
    InvalidNameFailure() => l10n.profileNameInvalid,
    InvalidImageFailure() => l10n.profileImageInvalid,
    ImageTooLargeFailure() => l10n.profileImageTooLarge,
    ConflictFailure() => l10n.profileConflict,
    UnauthorizedFailure() => l10n.profileSessionExpired,
    SessionRenewedRetryFailure() => l10n.profileSessionRenewedRetry,
    AccountMissingFailure() => l10n.profileAccountMissing,
    StorageUnavailableFailure() => l10n.profileStorageUnavailable,
    ServiceUnavailableFailure() => l10n.profileServiceUnavailable,
    ConnectionFailedFailure() => l10n.profileConnectionFailed,
    TimedOutFailure() => l10n.profileTimedOut,
    CancelledFailure() => l10n.profileCancelled,
    UnexpectedResponseFailure() => l10n.profileUnexpected,
  };
}

/// Profile screen view: renders the state passed by its page and forwards
/// actions. It owns no view-model and never imports Data.
class ProfileView extends StatelessWidget {
  const ProfileView({
    required this.profile,
    required this.avatarBytes,
    required this.isLoading,
    required this.isBusy,
    required this.failure,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onSignOut,
    required this.onEditName,
    required this.onChangePhoto,
    required this.onRetry,
    super.key,
  });

  final Profile? profile;
  final Uint8List? avatarBytes;
  final bool isLoading;
  final bool isBusy;
  final ProfileFailure? failure;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onSignOut;
  final VoidCallback onEditName;
  final VoidCallback onChangePhoto;
  final VoidCallback onRetry;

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
              child: Stack(
                children: [
                  Semantics(
                    label: l10n.profileAvatar,
                    child: CircleAvatar(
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
                  Positioned(
                    right: -AppLayout.sm,
                    bottom: -AppLayout.sm,
                    child: Semantics(
                      button: true,
                      enabled: !isBusy,
                      label: l10n.profileChangePhoto,
                      child: SizedBox(
                        width: kMinInteractiveDimension,
                        height: kMinInteractiveDimension,
                        child: InkWell(
                          onTap: isBusy ? null : onChangePhoto,
                          customBorder: const CircleBorder(),
                          child: Center(
                            child: Material(
                              color: colors.primary,
                              elevation: 2,
                              shape: const CircleBorder(),
                              child: Padding(
                                padding: const EdgeInsets.all(AppLayout.xs),
                                child: Icon(
                                  Icons.photo_camera_outlined,
                                  size: AppLayout.md,
                                  color: colors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: metrics.gap + AppLayout.xs),
            if (current == null && isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppLayout.md),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: AppLayout.sm),
                    Text(
                      l10n.profileLoading,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else if (current != null) ...[
              Text(
                current.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppLayout.sm),
              Text(
                current.email,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (failure != null) ...[
              const SizedBox(height: AppLayout.md),
              AppMessage(describeProfileFailure(l10n, failure), error: true),
              if (current == null)
                TextButton(
                  onPressed: isBusy ? null : onRetry,
                  child: Text(l10n.profileRetry),
                ),
            ],
            SizedBox(height: metrics.sectionGap),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: metrics.gap,
              children: [
                Semantics(
                  button: true,
                  enabled: !isBusy,
                  child: InkWell(
                    onTap: isBusy ? null : onEditName,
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
