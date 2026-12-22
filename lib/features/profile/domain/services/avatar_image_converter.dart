import 'dart:typed_data';

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';

/// Converts a selected image into the upload-ready static PNG.
///
/// Pure Dart contract; the implementation lives in Data because it depends
/// on the platform codecs. The server only accepts a valid static PNG
/// without an embedded colour profile (iCCP) and without compressed text
/// blocks (iTXt/zTXt), so the conversion re-encodes the decoded pixels and
/// never forwards the selected file bytes.
abstract interface class AvatarImageConverter {
  /// Converts [source] bytes into a static PNG within the upload limits.
  ///
  /// Throws [InvalidImageFailure] when the bytes cannot be decoded into an
  /// image, and [ImageTooLargeFailure] when the result cannot fit the
  /// 2 MiB contract limit even after downscaling.
  Future<Uint8List> convert(Uint8List source);
}
