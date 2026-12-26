/// Public route contracts of the auth feature.
abstract final class AuthRoute {
  static const path = '/login';
  static const name = 'login';

  static const Set<String> publicPaths = <String>{
    path,
    CreateAccountRoute.path,
    ResetPasswordRoute.path,
  };
}

/// Public route contract for the example account creation screen.
abstract final class CreateAccountRoute {
  static const path = '/signup';
  static const name = 'signup';
}

/// Public route contract for the example password recovery screen.
abstract final class ResetPasswordRoute {
  static const path = '/reset-password';
  static const name = 'reset-password';
}
