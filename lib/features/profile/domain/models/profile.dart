import 'dart:typed_data';

/// Server-confirmed profile of the signed-in holder.
///
/// Pure Dart: no Flutter, MobX or client imports. The Data layer maps the
/// published profile payload onto this model; the rest of the app only ever
/// sees this type. The identifier is the textual UUID of the account and
/// stays a [String] — never parse it into a numeric type. The e-mail and
/// the avatar metadata are read-only from the profile routes.
class Profile {
  Profile({
    required this.id,
    required this.name,
    required this.email,
    required this.avatar,
  });

  /// Server-side identifier of the holder (textual UUID).
  final String id;

  /// Display name normalized (trimmed) by the server's atomic write.
  final String name;

  /// E-mail of the account; not editable through the profile routes.
  final String email;

  /// Avatar metadata, or `null` while the holder has no photo. The photo
  /// bytes never travel inside the profile payload.
  final AvatarMetadata? avatar;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Profile &&
            other.id == id &&
            other.name == name &&
            other.email == email &&
            other.avatar == avatar);
  }

  @override
  int get hashCode => Object.hash(id, name, email, avatar);

  @override
  String toString() => 'Profile([redacted])';
}

/// Immutable metadata of the private avatar photo.
///
/// The app always downloads the photo bytes through the authenticated
/// avatar route; no public URL or storage credential ever exists here.
/// [sizeBytes] and [updatedAt] form the invalidation key of the local
/// photo cache: the bytes are downloaded again only when either changes.
class AvatarMetadata {
  AvatarMetadata({
    required this.contentType,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required DateTime updatedAt,
  }) : updatedAt = updatedAt.toUtc();

  /// Content type detected by the server from the real bytes.
  final String contentType;

  /// Exact size of the stored PNG, in bytes.
  final int sizeBytes;

  /// Width of the stored PNG, in pixels.
  final int width;

  /// Height of the stored PNG, in pixels.
  final int height;

  /// Server-side update instant of the photo, normalized to UTC.
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AvatarMetadata &&
            other.contentType == contentType &&
            other.sizeBytes == sizeBytes &&
            other.width == width &&
            other.height == height &&
            other.updatedAt == updatedAt);
  }

  @override
  int get hashCode =>
      Object.hash(contentType, sizeBytes, width, height, updatedAt);

  @override
  String toString() =>
      'AvatarMetadata(${width}x$height, $sizeBytes bytes, $updatedAt)';
}

/// Locally stored profile metadata and optional avatar bytes for the
/// signed-in holder, read from the internal database without network I/O.
class ProfileSnapshot {
  const ProfileSnapshot({required this.profile, this.avatarBytes});

  final Profile profile;
  final Uint8List? avatarBytes;
}
