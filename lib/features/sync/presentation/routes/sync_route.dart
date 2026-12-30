/// Public navigation contract of the Synchronization Center screen.
class SyncRoute {
  const SyncRoute._();

  /// Public location pushed from Profile (hides bottom navigation).
  static const String path = '/profile/sync';

  /// Stable route name for deep links and imperative navigation.
  static const String name = 'sync';
}
