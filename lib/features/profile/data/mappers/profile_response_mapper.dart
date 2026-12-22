import 'dart:convert';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/models/profile.dart';
import 'package:app_flutter/features/profile/domain/repositories/profile_repository.dart';

/// Maps the `ProfileResponse` body — the payload shared by every profile
/// route — onto the domain model.
///
/// Pure Data helper: validates the contract strictly (the holder
/// identifier, the normalized name, the read-only e-mail and the optional
/// avatar metadata with its published bounds) and throws
/// [UnexpectedResponseFailure] for any missing, mistyped, empty or
/// out-of-range field. The holder identifier stays a string here; the
/// repository checks it against the active session, which owns the account
/// isolation. Server error bodies never reach this mapper; only the
/// successful payload does.
abstract final class ProfileResponseMapper {
  /// Inclusive upper bound of the published avatar image size, in bytes.
  static const maxAvatarSizeBytes = 2097152;

  /// Inclusive upper bound of the published avatar dimensions, in pixels.
  static const maxAvatarDimension = 4096;

  /// The only content type the server detects from the real stored bytes.
  static const avatarContentType = 'image/png';

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static Profile toProfile(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }

    final id = decoded['id'];
    if (id is! String || !_uuidPattern.hasMatch(id)) {
      throw const UnexpectedResponseFailure();
    }
    final name = decoded['name'];
    if (name is! String) {
      throw const UnexpectedResponseFailure();
    }
    final trimmedName = name.trim();
    if (trimmedName.length < ProfileRepository.minNameLength ||
        trimmedName.length > ProfileRepository.maxNameLength) {
      throw const UnexpectedResponseFailure();
    }
    final email = decoded['email'];
    if (email is! String || email.trim().isEmpty) {
      throw const UnexpectedResponseFailure();
    }

    return Profile(
      id: id.toLowerCase(),
      name: name,
      email: email,
      avatar: _avatar(decoded['avatar']),
    );
  }

  static AvatarMetadata? _avatar(Object? value) {
    if (value == null) return null;
    if (value is! Map<String, dynamic>) {
      throw const UnexpectedResponseFailure();
    }
    if (value['contentType'] != avatarContentType) {
      throw const UnexpectedResponseFailure();
    }
    final sizeBytes = value['sizeBytes'];
    if (sizeBytes is! int || sizeBytes < 1 || sizeBytes > maxAvatarSizeBytes) {
      throw const UnexpectedResponseFailure();
    }
    final width = value['width'];
    if (width is! int || width < 1 || width > maxAvatarDimension) {
      throw const UnexpectedResponseFailure();
    }
    final height = value['height'];
    if (height is! int || height < 1 || height > maxAvatarDimension) {
      throw const UnexpectedResponseFailure();
    }
    final rawInstant = value['updatedAt'];
    final instant = rawInstant is String ? _utcInstant(rawInstant) : null;
    if (instant == null) {
      throw const UnexpectedResponseFailure();
    }
    return AvatarMetadata(
      contentType: avatarContentType,
      sizeBytes: sizeBytes,
      width: width,
      height: height,
      updatedAt: instant,
    );
  }

  // Java's Instant.toString() emits up to 9 fractional digits (nanoseconds).
  static final RegExp _instantPattern = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,9}))?Z$',
  );

  /// Parses the strict ISO-8601 UTC instants of the contract, rejecting
  /// out-of-range calendar components that would roll over into another
  /// month; returns `null` for anything else.
  static DateTime? _utcInstant(String value) {
    final match = _instantPattern.firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    if (month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final fraction = match.group(7);
    final normalized = fraction != null && fraction.length > 6
        ? '${value.substring(0, 20)}${fraction.substring(0, 6)}Z'
        : value;
    final parsed = DateTime.tryParse(normalized);
    if (parsed == null || !parsed.isUtc) return null;
    // Reject rollover: the parsed components must match the written ones.
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }
}
