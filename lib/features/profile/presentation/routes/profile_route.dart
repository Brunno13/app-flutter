/// Public navigation contract of the profile feature.
///
/// The application composition root builds routes from this descriptor and
/// never reaches into feature internals.
class ProfileRoute {
  const ProfileRoute._();

  /// Public location of the profile screen.
  static const String path = '/profile';

  /// Stable route name for deep links and imperative navigation.
  static const String name = 'profile';
}
