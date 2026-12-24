import 'dart:convert';

import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';

/// Password policy shared by validation and `PUT /auth/password` submission.
///
/// Passwords are never trimmed so the exact bytes typed by the user are
/// checked and transmitted.
abstract final class SecurityPasswordPolicy {
  static const int minNewPasswordCodePoints = 15;
  static const int maxNewPasswordUtf8Bytes = 72;

  static InvalidPasswordFailure? validate({
    required String currentPassword,
    required String newPassword,
  }) {
    if (currentPassword.isEmpty || newPassword.isEmpty) {
      return const InvalidPasswordFailure(PasswordPolicyIssue.empty);
    }
    if (newPassword.runes.length < minNewPasswordCodePoints) {
      return const InvalidPasswordFailure(PasswordPolicyIssue.tooShort);
    }
    if (utf8.encode(newPassword).length > maxNewPasswordUtf8Bytes) {
      return const InvalidPasswordFailure(PasswordPolicyIssue.tooLong);
    }
    if (newPassword == currentPassword) {
      return const InvalidPasswordFailure(PasswordPolicyIssue.sameAsCurrent);
    }
    return null;
  }
}

/// Pure-Dart contract for active device sessions and password updates
/// backed by API Quarkus v1.5.0 (AQK-13).
abstract interface class SecurityAccountRepository {
  /// Returns all active sessions of the signed-in account ordered by
  /// `lastUsedAt` descending.
  Future<List<ActiveSession>> listSessions();

  /// Revokes a single session by its canonical UUID (including the current
  /// session when its id is passed).
  Future<void> revokeSession(String sessionId);

  /// Revokes every other active session while keeping the current one.
  Future<void> revokeOtherSessions();

  /// Updates the account password. On HTTP 204, the server revokes all
  /// other active sessions automatically.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
