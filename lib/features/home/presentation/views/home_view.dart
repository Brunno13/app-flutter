import 'package:flutter/material.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    required this.isDarkMode,
    required this.onOpenNotes,
    required this.onDarkModeChanged,
    super.key,
  });

  final bool isDarkMode;
  final VoidCallback onOpenNotes;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Foundation ready'),
            const SizedBox(height: 24),
            ListTile(
              title: const Text('Notes'),
              leading: const Icon(Icons.note_outlined),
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
