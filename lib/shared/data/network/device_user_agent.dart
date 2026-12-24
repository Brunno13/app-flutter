import 'package:flutter/services.dart';

/// Raw platform metadata collected from the lightweight native
/// `app_flutter/device_info` channel.
class DeviceDescriptor {
  const DeviceDescriptor({
    required this.platform,
    required this.osVersion,
    this.deviceName,
    this.model,
    this.manufacturer,
    this.isSimulator = false,
  });

  final String platform;
  final String osVersion;
  final String? deviceName;
  final String? model;
  final String? manufacturer;
  final bool isSimulator;
}

/// Formats and strictly sanitizes human-readable HTTP `User-Agent` strings
/// sent by `app-flutter` to API Quarkus (AFT-30).
///
/// The resulting value is guaranteed to contain printable ASCII only
/// (`0x20`–`0x7E`), no control characters, and at most [maxLength] characters
/// (matching the API Quarkus `v1.5.0` limit).
abstract final class DeviceUserAgent {
  static const int maxLength = 256;
  static const String channelName = 'app_flutter/device_info';
  static const String defaultUserAgent = 'AppFlutter';

  static const Set<String> _genericAppleNames = {
    'iphone',
    'ipad',
    'ipod',
    'ipod touch',
  };

  /// Common Latin accented characters mapped to plain ASCII equivalents so
  /// user-assigned device names stay readable in HTTP headers (e.g.
  /// `"iPhone de João"` -> `"iPhone de Joao"`).
  static const Map<String, String> _asciiMap = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'À': 'A',
    'Á': 'A',
    'Â': 'A',
    'Ã': 'A',
    'Ä': 'A',
    'Å': 'A',
    'ç': 'c',
    'Ç': 'C',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'È': 'E',
    'É': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'Ì': 'I',
    'Í': 'I',
    'Î': 'I',
    'Ï': 'I',
    'ñ': 'n',
    'Ñ': 'N',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'Ò': 'O',
    'Ó': 'O',
    'Ô': 'O',
    'Õ': 'O',
    'Ö': 'O',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'Ù': 'U',
    'Ú': 'U',
    'Û': 'U',
    'Ü': 'U',
    'ý': 'y',
    'ÿ': 'y',
    'Ý': 'Y',
  };

  /// Maps common Apple `utsname.machine` identifiers to readable names when
  /// iOS 16+ hides the user-assigned name behind `"iPhone"`/`"iPad"`.
  static const Map<String, String> _appleModels = {
    'iPhone14,2': 'iPhone 13 Pro',
    'iPhone14,3': 'iPhone 13 Pro Max',
    'iPhone14,4': 'iPhone 13 mini',
    'iPhone14,5': 'iPhone 13',
    'iPhone14,6': 'iPhone SE (3rd gen)',
    'iPhone14,7': 'iPhone 14',
    'iPhone14,8': 'iPhone 14 Plus',
    'iPhone15,2': 'iPhone 14 Pro',
    'iPhone15,3': 'iPhone 14 Pro Max',
    'iPhone15,4': 'iPhone 15',
    'iPhone15,5': 'iPhone 15 Plus',
    'iPhone16,1': 'iPhone 15 Pro',
    'iPhone16,2': 'iPhone 15 Pro Max',
    'iPhone17,1': 'iPhone 16 Pro',
    'iPhone17,2': 'iPhone 16 Pro Max',
    'iPhone17,3': 'iPhone 16',
    'iPhone17,4': 'iPhone 16 Plus',
    'iPhone17,5': 'iPhone 16e',
  };

  /// Queries the native channel and returns a sanitized `User-Agent`, or
  /// `null` when unavailable (host tests, unsupported platforms, channel error).
  static Future<String?> resolve({
    MethodChannel channel = const MethodChannel(channelName),
  }) async {
    try {
      final raw = await channel.invokeMethod<Map<Object?, Object?>>(
        'getDeviceInfo',
      );
      if (raw == null) return null;
      final platform = _readString(raw['platform']) ?? '';
      final osVersion = _readString(raw['osVersion']) ?? '';
      final deviceName = _readString(raw['deviceName']);
      final model = _readString(raw['model']);
      final manufacturer = _readString(raw['manufacturer']);
      final isSimulator = raw['isSimulator'] == true;
      if (platform.isEmpty &&
          (deviceName == null || deviceName.isEmpty) &&
          (model == null || model.isEmpty)) {
        return null;
      }
      return format(
        DeviceDescriptor(
          platform: platform,
          osVersion: osVersion,
          deviceName: deviceName,
          model: model,
          manufacturer: manufacturer,
          isSimulator: isSimulator,
        ),
      );
    } on Object {
      return null;
    }
  }

  /// Formats a [DeviceDescriptor] into a concise readable label such as
  /// `"iPhone de Brunno (iOS 27.2)"`, `"iPhone 17 Simulator (iOS 27.2)"`, or
  /// `"Pixel 9 (Android 15)"`.
  static String format(DeviceDescriptor descriptor) {
    final platform = descriptor.platform.trim();
    final osVersion = descriptor.osVersion.trim();
    final rawName = descriptor.deviceName?.trim() ?? '';
    final rawModel = descriptor.model?.trim() ?? '';
    final rawManufacturer = descriptor.manufacturer?.trim() ?? '';
    final lowerPlatform = platform.toLowerCase();
    final isApple =
        lowerPlatform == 'ios' ||
        lowerPlatform == 'ipados' ||
        lowerPlatform.contains('iphone');

    String label;
    if (isApple) {
      final readableModel = _appleModels[rawModel] ?? rawModel;
      final isGeneric = _genericAppleNames.contains(rawName.toLowerCase());
      if (rawName.isNotEmpty && !isGeneric) {
        label = rawName;
      } else if (readableModel.isNotEmpty) {
        label = readableModel;
      } else if (rawName.isNotEmpty) {
        label = rawName;
      } else {
        label = platform;
      }
      if (descriptor.isSimulator &&
          !label.toLowerCase().contains('simulator')) {
        label = '$label Simulator';
      }
    } else {
      if (rawName.isNotEmpty) {
        label = rawName;
      } else if (rawModel.isNotEmpty) {
        if (rawManufacturer.isNotEmpty &&
            !rawModel.toLowerCase().startsWith(rawManufacturer.toLowerCase())) {
          label = '$rawManufacturer $rawModel';
        } else {
          label = rawModel;
        }
      } else {
        label = platform;
      }
      final lowerLabel = label.toLowerCase();
      if (descriptor.isSimulator &&
          !lowerLabel.contains('emulator') &&
          !lowerLabel.contains('sdk')) {
        label = '$label Emulator';
      }
    }

    final base = label.trim().isEmpty ? defaultUserAgent : label.trim();
    final osInfo = [
      if (platform.isNotEmpty) platform,
      if (osVersion.isNotEmpty) osVersion,
    ].join(' ');
    final combined = osInfo.isEmpty ? base : '$base ($osInfo)';
    return sanitize(combined);
  }

  /// Transliterates common accented characters, strips control and non-ASCII
  /// characters, collapses whitespace, and caps length to [maxLength].
  static String sanitize(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      final char = String.fromCharCode(rune);
      final mapped = _asciiMap[char];
      if (mapped != null) {
        buffer.write(mapped);
      } else if (rune >= 0x20 && rune <= 0x7E) {
        buffer.writeCharCode(rune);
      } else {
        buffer.write(' ');
      }
    }
    final collapsed = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return defaultUserAgent;
    if (collapsed.length <= maxLength) return collapsed;
    return collapsed.substring(0, maxLength).trimRight();
  }

  static String? _readString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
