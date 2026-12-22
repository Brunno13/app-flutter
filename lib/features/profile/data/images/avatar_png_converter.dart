import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:app_flutter/features/profile/domain/services/avatar_image_converter.dart';

/// [AvatarImageConverter] backed by the platform codecs of dart:ui.
///
/// Decodes any format the platform supports (JPEG, WebP, HEIC, GIF, PNG,
/// ...) with decode-time downsampling when the image exceeds the contract
/// dimensions, then re-encodes the decoded pixels as a static PNG. The
/// re-encoding inherently drops embedded colour profiles (iCCP), compressed
/// text blocks (iTXt/zTXt) and animation chunks (acTL/fcTL/fdAT), because
/// only the pixels of the first frame survive the round trip — exactly the
/// shape the server validates. The original file bytes never reach the
/// network.
class AvatarPngConverter implements AvatarImageConverter {
  /// Longest-side bound of the published contract, in pixels.
  static const int maxDimension = 4096;

  /// Inclusive upper bound of the stored image, in bytes (2 MiB).
  static const int maxBytes = 2097152;

  /// Sanity bound for the source size: bytes above it cannot produce a
  /// valid avatar and are rejected before decoding.
  static const int maxSourceBytes = 33554432;

  /// Sanity bound for the intrinsic dimensions: images beyond it are
  /// rejected before the pixel decode starts.
  static const int maxIntrinsicDimension = 16384;

  /// Floor of the downscaling loop: below it the image is no longer an
  /// avatar and the byte bound cannot converge.
  static const int minDimension = 64;

  /// Upper bound of the downscaling rounds; the loop converges in a few
  /// rounds for photographic content.
  static const int maxRounds = 16;

  @override
  Future<Uint8List> convert(Uint8List source) async {
    if (source.isEmpty || source.length > maxSourceBytes) {
      throw const InvalidImageFailure();
    }
    final ui.ImmutableBuffer buffer;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(source);
    } on Object {
      throw const InvalidImageFailure();
    }
    final ui.Codec codec;
    final ui.Image decoded;
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width > maxIntrinsicDimension ||
          descriptor.height > maxIntrinsicDimension) {
        throw const InvalidImageFailure();
      }
      // Downsample during the decode when the image exceeds the contract
      // dimension, keeping the aspect ratio.
      final longest = math.max(descriptor.width, descriptor.height);
      int? targetWidth;
      int? targetHeight;
      if (longest > maxDimension) {
        final scale = maxDimension / longest;
        targetWidth = math.max(1, (descriptor.width * scale).floor());
        targetHeight = math.max(1, (descriptor.height * scale).floor());
      }
      codec = await descriptor.instantiateCodec(
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      final ui.FrameInfo frame;
      try {
        frame = await codec.getNextFrame();
      } finally {
        codec.dispose();
      }
      decoded = frame.image;
    } on Object {
      throw const InvalidImageFailure();
    } finally {
      // The buffer may only be released after the codec finished reading
      // it, so it lives until the frame is in hand.
      buffer.dispose();
    }
    var current = decoded;
    try {
      var encoded = await _encodePng(current);
      var rounds = 0;
      while (encoded.length > maxBytes) {
        if (rounds++ >= maxRounds) throw const ImageTooLargeFailure();
        // The PNG size scales approximately with the pixel count; one
        // estimated step plus the round bound keeps convergence bounded.
        final scale = math.sqrt(maxBytes / encoded.length) * 0.9;
        final floorWidth = math.min(current.width, minDimension);
        final floorHeight = math.min(current.height, minDimension);
        final nextWidth = math.max(floorWidth, (current.width * scale).floor());
        final nextHeight = math.max(
          floorHeight,
          (current.height * scale).floor(),
        );
        if (nextWidth == current.width && nextHeight == current.height) {
          throw const ImageTooLargeFailure();
        }
        final ui.Image next;
        try {
          next = await _drawScaled(current, nextWidth, nextHeight);
        } on Object {
          throw const InvalidImageFailure();
        }
        final previous = current;
        current = next;
        if (!identical(previous, decoded)) previous.dispose();
        encoded = await _encodePng(current);
      }
      return encoded;
    } finally {
      if (!identical(current, decoded)) current.dispose();
      decoded.dispose();
    }
  }

  Future<Uint8List> _encodePng(ui.Image image) async {
    final ByteData? data;
    try {
      data = await image.toByteData(format: ui.ImageByteFormat.png);
    } on Object {
      throw const InvalidImageFailure();
    }
    if (data == null) throw const InvalidImageFailure();
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<ui.Image> _drawScaled(ui.Image source, int width, int height) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..isAntiAlias = true;
    canvas.drawImageRect(
      source,
      ui.Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      paint,
    );
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(width, height);
    } finally {
      picture.dispose();
    }
  }
}
