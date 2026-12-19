/// Immutable domain model of the authenticated user.
///
/// Pure Dart: no Flutter, MobX or client imports. The Data layer maps the
/// published login payload onto this model; the rest of the app only ever
/// sees this type. The server-side identifier is a textual UUID and stays a
/// [String] — never parse it into a numeric type.
class AuthUser {
  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required List<String> roles,
  }) : roles = List<String>.unmodifiable(roles);

  /// Server-side identifier of the account (textual UUID).
  final String id;

  final String name;
  final String email;

  /// Roles granted by the server; the server decides authorization.
  final List<String> roles;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AuthUser &&
            other.id == id &&
            other.name == name &&
            other.email == email &&
            _rolesEqual(roles, other.roles));
  }

  static bool _rolesEqual(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(id, name, email, Object.hashAll(roles));

  @override
  String toString() => 'AuthUser(id: $id, email: $email)';
}
