/// Public navigation contract of the security screen.
///
/// The application composition root builds routes from this descriptor and
/// never reaches into feature internals.
class SecurityRoute {
  const SecurityRoute._();

  /// Public location of the security screen.
  static const String path = '/profile/security';

  /// Stable route name for deep links and imperative navigation.
  static const String name = 'security';
}
