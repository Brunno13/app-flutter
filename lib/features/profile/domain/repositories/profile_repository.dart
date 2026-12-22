import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/models/profile.dart';

/// Contract of the profile slice: read and edit the signed-in holder.
///
/// Pure Dart. The holder is always derived server-side from the verified
/// access token — no operation accepts a client-supplied user identifier.
/// The Data adapter owns the Bearer credential, validates the published
/// payloads strictly and maps failures onto [ProfileFailure]; credentials
/// never travel through this interface.
abstract interface class ProfileRepository {
  /// Inclusive character bounds of the display name after trimming, as
  /// measured in UTF-16 code units by the published contract.
  static const int minNameLength = 1;
  static const int maxNameLength = 100;

  /// Reads the server-confirmed profile of the signed-in holder.
  Future<Profile> fetchProfile();

  /// Replaces the display name with the server-confirmed result.
  ///
  /// [name] is trimmed and must hold 1 to 100 characters after trimming;
  /// values outside the contract are rejected locally without spending a
  /// request. The e-mail and the roles are not editable here.
  Future<Profile> updateName(String name);

  /// Uploads [pngBytes] as the new avatar and returns the updated profile.
  ///
  /// [pngBytes] must already be a valid static PNG within the contract
  /// limits (at most 2 MiB and 4096 x 4096 pixels); conversion belongs to
  /// the image pipeline, not to this contract. On any failure the previous
  /// photo stays active.
  Future<Profile> uploadAvatar(Uint8List pngBytes);

  /// Downloads the authenticated avatar bytes.
  ///
  /// Returns `null` when the holder has no photo: the avatar route answers
  /// 404 in that case and the UI shows its local placeholder. Any other
  /// outcome surfaces as a [ProfileFailure].
  Future<Uint8List?> downloadAvatar();

  /// Removes the avatar. The operation is idempotent: removing without a
  /// photo succeeds and the UI returns to the placeholder.
  Future<void> deleteAvatar();
}
