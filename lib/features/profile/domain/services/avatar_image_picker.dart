import 'dart:typed_data';

/// Source the user picks the avatar image from.
enum AvatarImageOrigin { camera, gallery }

/// Presents the system image source and returns the selected bytes.
///
/// Pure Dart contract; the implementation lives in Presentation because it
/// launches the platform picker UI. Implementations return the original
/// file bytes without converting or resizing — that is the converter's
/// job — and resolve to `null` when the user cancels.
abstract interface class AvatarImagePicker {
  /// Returns the bytes of the image selected from [origin], or `null`
  /// when the selection was cancelled.
  Future<Uint8List?> pick(AvatarImageOrigin origin);
}
