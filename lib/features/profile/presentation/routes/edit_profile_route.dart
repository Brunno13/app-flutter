/// Public navigation contract of the edit profile screen.
///
/// The application composition root builds routes from this descriptor and
/// never reaches into feature internals.
class EditProfileRoute {
  const EditProfileRoute._();

  /// Public location of the edit profile screen.
  static const String path = '/profile/edit';

  /// Stable route name for deep links and imperative navigation.
  static const String name = 'editProfile';
}
