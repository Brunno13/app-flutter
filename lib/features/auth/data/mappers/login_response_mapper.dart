import 'dart:convert';

import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';

/// Result of parsing the published login payload: the local session plus
/// the opaque access credential, which stays inside the Data adapter.
typedef LoginResult = ({AuthSession session, String accessToken});

/// Maps the `/auth/login` response body onto domain models.
///
/// Pure Data helper: validates the contract strictly and throws
/// [UnexpectedResponseFailure] for any missing, mistyped, empty or
/// out-of-range field. Server error bodies never reach this mapper; only
/// the successful payload does.
abstract final class LoginResponseMapper {
  /// Upper bound of the published `expiresIn` contract, in seconds.
  static const maxExpiresInSeconds = 3600;

  static LoginResult toLoginResult(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }

    final accessToken = decoded['accessToken'];
    if (accessToken is! String || accessToken.isEmpty) {
      throw const UnexpectedResponseFailure();
    }
    if (decoded['tokenType'] != 'Bearer') {
      throw const UnexpectedResponseFailure();
    }
    final expiresIn = decoded['expiresIn'];
    if (expiresIn is! int || expiresIn < 1 || expiresIn > maxExpiresInSeconds) {
      throw const UnexpectedResponseFailure();
    }

    final user = decoded['user'];
    if (user is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }
    final id = user['id'];
    final email = user['email'];
    if (id is! String || id.isEmpty || email is! String || email.isEmpty) {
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
      if (role is! String) {
        throw const UnexpectedResponseFailure();
      }
      roleList.add(role);
    }

    // expiresIn counts seconds from issuance; the issuance instant is the
    // moment the successful response was received.
    final issuedAt = DateTime.now().toUtc();
    final session = AuthSession(
      user: AuthUser(id: id, name: name, email: email, roles: roleList),
      issuedAt: issuedAt,
      expiresAt: issuedAt.add(Duration(seconds: expiresIn)),
    );
    return (session: session, accessToken: accessToken);
  }
}
