/// Persist the choice, not the current device brightness.
enum ThemeChoice { light, dark, auto }

/// One deployment per instance. Only a confirmed account can load its choice.
abstract interface class ThemePreferences {
  ThemeChoice? read(String userId);
  void write(String userId, ThemeChoice choice);
  void clear();
}
