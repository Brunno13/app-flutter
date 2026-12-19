/// Public navigation contract of the home feature.
///
/// The application composition root builds routes from this descriptor and
/// never reaches into feature internals.
class HomeRoute {
  const HomeRoute._();

  /// Public location of the home screen.
  static const String path = '/';

  /// Stable route name for deep links and imperative navigation.
  static const String name = 'home';
}
