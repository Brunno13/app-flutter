import 'package:app_flutter/shared/presentation/app_layout.dart';
import 'package:app_flutter/shared/presentation/settings_card.dart';
import 'package:flutter/material.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    required this.name,
    required this.email,
    required this.onSignOut,
    required this.themeMode,
    required this.onThemeChanged,
    super.key,
  });

  final String name;
  final String email;
  final VoidCallback onSignOut;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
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
              child: CircleAvatar(
                radius: metrics.avatarRadius,
                backgroundImage: const AssetImage('assets/profile/flowers.jpg'),
              ),
            ),
            SizedBox(height: metrics.gap + AppLayout.xs),
            Text(
              name,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppLayout.sm),
            Text(
              email,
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
                SettingsCard(
                  metrics: metrics,
                  icon: const Icon(Icons.edit_outlined),
                  title: 'Edit Profile Data',
                  trailing: arrow,
                  enabled: false,
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: const Icon(Icons.security),
                  title: 'Security & Sessions',
                  trailing: arrow,
                  enabled: false,
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: const Icon(Icons.dark_mode_outlined),
                  title: 'App Theme',
                  child: ChoiceButtons<ThemeMode>(
                    choices: const {
                      ThemeMode.light: 'LIGHT',
                      ThemeMode.dark: 'DARK',
                      ThemeMode.system: 'AUTO',
                    },
                    value: themeMode,
                    onChanged: onThemeChanged,
                  ),
                ),
                SettingsCard(
                  metrics: metrics,
                  icon: Icon(Icons.wifi, color: colors.tertiary),
                  title: 'Offline Mode',
                  subtitle: 'Save data on device',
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
                  child: const Text('Sign Out'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
