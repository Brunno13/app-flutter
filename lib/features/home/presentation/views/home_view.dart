import 'package:flutter/material.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    required this.isDarkMode,
    required this.onOpenNotes,
    required this.onDarkModeChanged,
    this.signedInEmail,
    this.onSignOut,
    super.key,
  });

  final bool isDarkMode;
  final VoidCallback? onOpenNotes;
  final ValueChanged<bool> onDarkModeChanged;

  /// Email of the signed-in user; `null` hides the session section.
  final String? signedInEmail;

  /// Ends the local session; `null` hides the sign-out control.
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final email = signedInEmail;
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Foundation ready'),
            const SizedBox(height: 24),
            if (email != null) ...[
              ListTile(
                title: const Text('Signed in'),
                subtitle: Text(email),
                leading: const Icon(Icons.person_outline),
              ),
              const SizedBox(height: 8),
            ],
            if (onSignOut != null) ...[
              OutlinedButton.icon(
                onPressed: onSignOut,
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
              const SizedBox(height: 8),
            ],
            ListTile(
              title: const Text('Notes'),
              leading: const Icon(Icons.note_outlined),
              enabled: onOpenNotes != null,
              subtitle: onOpenNotes == null
                  ? const Text('Renewing session…')
                  : null,
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenNotes,
            ),
            SwitchListTile(
              title: const Text('Dark theme'),
              subtitle: Text(
                isDarkMode ? 'Dark mode enabled' : 'Light mode enabled',
              ),
              secondary: Icon(isDarkMode ? Icons.dark_mode : Icons.light_mode),
              value: isDarkMode,
              onChanged: onDarkModeChanged,
            ),
          ],
        ),
      ),
    );
  }
}
