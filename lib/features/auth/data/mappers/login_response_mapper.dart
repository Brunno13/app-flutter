import 'dart:convert';

import 'package:app_flutter/features/auth/domain/errors/auth_failure.dart';
import 'package:app_flutter/features/auth/domain/models/auth_session.dart';
import 'package:app_flutter/features/auth/domain/models/auth_user.dart';

/// Maps the `/auth/login` response body onto domain models.
///
/// Pure Data helper: validates the contract strictly and throws
/// [UnexpectedResponseFailure] for any missing, mistyped, empty or
/// out-of-range field. Server error bodies never reach this mapper; only
/// the successful payload does.
abstract final class LoginResponseMapper {
  /// Upper bound of the published `expiresIn` contract, in seconds.
  static const maxExpiresInSeconds = 3600;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static AuthSession toSession(String body, {required DateTime requestedAt}) {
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
    if (accessToken is! String || accessToken.trim().isEmpty) {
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
    if (id is! String ||
        !_uuid.hasMatch(id) ||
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
      if (role is! String) {
        throw const UnexpectedResponseFailure();
      }
      roleList.add(role);
    }

    // The server issues the credential during the request. Use the start
    // as a conservative bound so network latency cannot extend validity.
    return AuthSession(
      user: AuthUser(
        id: id.toLowerCase(),
        name: name,
        email: email,
        roles: roleList,
      ),
      issuedAt: requestedAt,
      expiresAt: requestedAt.add(Duration(seconds: expiresIn)),
    );
  }
}
