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
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 690;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 380 ? 20 : 40,
              vertical: 16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: compact ? 36 : 50,
                        backgroundImage: const AssetImage(
                          'assets/profile/flowers.jpg',
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 22),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: compact ? 24 : 64),
                    const _Setting(
                      icon: Icons.edit_outlined,
                      title: 'Edit Profile Data',
                    ),
                    const SizedBox(height: 15),
                    const _Setting(
                      icon: Icons.security,
                      title: 'Security & Sessions',
                    ),
                    const SizedBox(height: 15),
                    _Setting(
                      icon: Icons.dark_mode_outlined,
                      title: 'App Theme',
                      child: Row(
                        children: [
                          for (final mode in [
                            ThemeMode.light,
                            ThemeMode.dark,
                            ThemeMode.system,
                          ]) ...[
                            if (mode != ThemeMode.light)
                              const SizedBox(width: 8),
                            Expanded(
                              child: _ThemeButton(
                                mode: mode,
                                selected: mode == themeMode,
                                onTap: () => onThemeChanged(mode),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    const _Setting(
                      icon: Icons.wifi,
                      title: 'Offline Mode',
                      subtitle: 'Save data on device',
                      trailing: Switch(value: false, onChanged: null),
                    ),
                    const SizedBox(height: 15),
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
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.child,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final panel = Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: subtitle == null ? colors.onSurface : Colors.green,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (child == null)
                trailing ??
                    Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
          if (child != null) ...[const SizedBox(height: 12), child!],
        ],
      ),
    );
    if (child != null) return panel;
    return Semantics(
      enabled: false,
      button: trailing == null,
      hint: 'Coming soon',
      child: panel,
    );
  }
}

class _ThemeButton extends StatelessWidget {
  const _ThemeButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });
  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          backgroundColor: selected
              ? colors.primary
              : theme.scaffoldBackgroundColor,
          foregroundColor: selected ? colors.onPrimary : colors.onSurface,
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(switch (mode) {
          ThemeMode.light => 'LIGHT',
          ThemeMode.dark => 'DARK',
          ThemeMode.system => 'AUTO',
        }, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
