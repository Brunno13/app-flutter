import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_flutter/features/profile/data/images/avatar_png_converter.dart';
import 'package:app_flutter/features/profile/domain/errors/profile_failure.dart';
import 'package:flutter_test/flutter_test.dart';

/// A solid-color PNG generated on the host.
Future<Uint8List> _makePng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF3366CC),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// A pseudo-random RGBA buffer encoded as a nearly incompressible PNG.
Future<Uint8List> _makeNoisePng(int side) async {
  final raw = Uint8List(side * side * 4);
  var state = 0x12345678;
  for (var i = 0; i < raw.length; i += 4) {
    state = (state * 1103515245 + 12345) & 0x7fffffff;
    raw[i] = (state >> 7) & 0xff;
    raw[i + 1] = (state >> 14) & 0xff;
    raw[i + 2] = (state >> 21) & 0xff;
    raw[i + 3] = 0xff;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(raw);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: side,
    height: side,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  codec.dispose();
  buffer.dispose();
  return data!.buffer.asUint8List();
}

/// Decodes a PNG on the host and returns its dimensions.
Future<({int width, int height})> _decodeDimensions(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final dimensions = (width: frame.image.width, height: frame.image.height);
  frame.image.dispose();
  codec.dispose();
  return dimensions;
}

/// Chunk types present in a PNG, in order.
List<String> _pngChunkTypes(Uint8List png) {
  final types = <String>[];
  var offset = 8; // signature
  while (offset + 8 <= png.length) {
    final length = ByteData.sublistView(png, offset, offset + 4).getUint32(0);
    types.add(String.fromCharCodes(png, offset + 4, offset + 8));
    offset += 12 + length; // length + type + data + CRC
  }
  return types;
}

/// Standard IEEE CRC-32 used for PNG chunk integrity.
int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      final mask = -(crc & 1);
      crc = (crc >> 1) ^ (0xEDB88320 & mask);
    }
  }
  return crc ^ 0xFFFFFFFF;
}

/// Inserts ancillary PNG chunks right before `IEND`.
Uint8List _injectChunksBeforeIend(
  Uint8List png,
  List<({String type, List<int> data})> chunks,
) {
  final iendOffset = png.length - 12; // 4 length + 4 "IEND" + 4 CRC
  final builder = BytesBuilder(copy: false)..add(png.sublist(0, iendOffset));
  for (final chunk in chunks) {
    final header = ByteData(4)..setUint32(0, chunk.data.length);
    final typeBytes = chunk.type.codeUnits;
    final crcInput = <int>[...typeBytes, ...chunk.data];
    final crc = ByteData(4)..setUint32(0, _crc32(crcInput));
    builder
      ..add(header.buffer.asUint8List())
      ..add(typeBytes)
      ..add(chunk.data)
      ..add(crc.buffer.asUint8List());
  }
  builder.add(png.sublist(iendOffset));
  return builder.takeBytes();
}

void main() {
  final converter = AvatarPngConverter();

  test('strips forbidden iCCP, iTXt and zTXt metadata chunks', () async {
    final base = await _makePng(64, 48);
    final withMetadata = _injectChunksBeforeIend(base, [
      (type: 'iCCP', data: [65, 0, 0, 0x78, 0x9C, 0x03, 0, 0, 0, 0, 1]),
      (type: 'iTXt', data: 'Comment\x00\x00\x00\x00\x00note'.codeUnits),
      (type: 'zTXt', data: [65, 0, 0, 0x78, 0x9C, 0x03, 0, 0, 0, 0, 1]),
    ]);
    final inputTypes = _pngChunkTypes(withMetadata);
    expect(inputTypes, containsAll(['iCCP', 'iTXt', 'zTXt']));

    final converted = await converter.convert(withMetadata);
    final outputTypes = _pngChunkTypes(converted);
    for (final forbidden in ['acTL', 'fcTL', 'fdAT', 'iTXt', 'zTXt', 'iCCP']) {
      expect(outputTypes, isNot(contains(forbidden)), reason: forbidden);
    }
    expect(await _decodeDimensions(converted), (width: 64, height: 48));
  });

  test('re-encodes a PNG as a clean static PNG', () async {
    final source = await _makePng(64, 48);

    final converted = await converter.convert(source);

    expect(converted.length, greaterThan(8));
    expect(converted.sublist(0, 8), [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ]);
    final types = _pngChunkTypes(converted);
    expect(types, contains('IHDR'));
    expect(types, contains('IDAT'));
    expect(types, contains('IEND'));
    for (final forbidden in ['acTL', 'fcTL', 'fdAT', 'iTXt', 'zTXt', 'iCCP']) {
      expect(types, isNot(contains(forbidden)), reason: forbidden);
    }
    expect(await _decodeDimensions(converted), (width: 64, height: 48));
    expect(converted.length, lessThanOrEqualTo(AvatarPngConverter.maxBytes));
  });

  test('rejects an empty payload', () async {
    await expectLater(
      converter.convert(Uint8List(0)),
      throwsA(isA<InvalidImageFailure>()),
    );
  });

  test('rejects a payload that is not an image', () async {
    await expectLater(
      converter.convert(
        Uint8List.fromList('this is definitely not an image'.codeUnits),
      ),
      throwsA(isA<InvalidImageFailure>()),
    );
  });

  test('rejects a payload above the source sanity bound', () async {
    await expectLater(
      converter.convert(Uint8List(AvatarPngConverter.maxSourceBytes + 1)),
      throwsA(isA<InvalidImageFailure>()),
    );
  });

  test('downsamples beyond the contract dimension', () async {
    final source = await _makePng(5000, 100);

    final converted = await converter.convert(source);
    final dimensions = await _decodeDimensions(converted);

    expect(
      dimensions.width,
      lessThanOrEqualTo(AvatarPngConverter.maxDimension),
    );
    expect(
      dimensions.height,
      lessThanOrEqualTo(AvatarPngConverter.maxDimension),
    );
    expect(dimensions.width, greaterThan(0));
    expect(dimensions.height, greaterThan(0));
    // The 50:1 aspect ratio survives the round trip.
    final ratio = dimensions.width / dimensions.height;
    expect(ratio, greaterThan(40));
    expect(ratio, lessThan(60));
  });

  test('shrinks an oversized encoding below the upload limit', () async {
    // A noisy image whose first PNG encoding is far above the 2 MiB bound,
    // forcing the downscaling loop to converge.
    final source = await _makeNoisePng(2500);
    expect(source.length, greaterThan(AvatarPngConverter.maxBytes));

    final converted = await converter.convert(source);

    expect(converted.length, lessThanOrEqualTo(AvatarPngConverter.maxBytes));
    final dimensions = await _decodeDimensions(converted);
    expect(
      dimensions.width,
      greaterThanOrEqualTo(AvatarPngConverter.minDimension),
    );
    expect(
      dimensions.height,
      greaterThanOrEqualTo(AvatarPngConverter.minDimension),
    );
  });

  test(
    'preserves narrow aspect ratio when shrinking past minDimension',
    () async {
      final source = await _makePng(5000, 30);

      final converted = await converter.convert(source);
      final dimensions = await _decodeDimensions(converted);

      expect(
        dimensions.width,
        lessThanOrEqualTo(AvatarPngConverter.maxDimension),
      );
      expect(dimensions.height, lessThanOrEqualTo(30));
      expect(dimensions.height, greaterThan(0));
    },
  );
}
