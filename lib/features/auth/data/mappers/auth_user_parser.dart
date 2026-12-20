import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';

import 'textual_uuid.dart';

/// Parses the `PersistedAuthenticatedUserResponse` payload shared by the
/// login, refresh and session-identity responses.
///
/// Pure Data helper: validates strictly and throws
/// [UnexpectedResponseFailure] for any missing, mistyped or out-of-contract
/// field. The identifier is normalized to lowercase.
abstract final class AuthUserParser {
  static AuthUser parse(Object? user) {
    if (user is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }
    final id = user['id'];
    final email = user['email'];
    if (id is! String ||
        !TextualUuid.isValid(id) ||
        email is! String ||
        email.trim().isEmpty) {
      throw const UnexpectedResponseFailure();
    }
    final name = user['name'];
    if (name is! String) {
      throw const UnexpectedResponseFailure();
    }
    final roles = user['roles'];
    if (roles is! List) {
      throw const UnexpectedResponseFailure();
    }
    final roleList = <String>[];
    for (final role in roles) {
      if (role is! String || roleList.contains(role)) {
        throw const UnexpectedResponseFailure();
      }
      roleList.add(role);
    }
    return AuthUser(
      id: id.toLowerCase(),
      name: name,
      email: email,
      roles: roleList,
    );
  }
}
