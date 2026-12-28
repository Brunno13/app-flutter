import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:flutter/services.dart';

/// Reads the installed application version (`MAJOR.MINOR.PATCH`) from the
/// lightweight native `app_flutter/device_info` channel without adding a
/// third-party dependency to `pubspec.lock`.
abstract final class DeviceAppVersion {
  static const String channelName = 'app_flutter/device_info';
  static const String methodName = 'getAppVersion';

  /// Returns the parsed installed [AppVersion], or `null` when unavailable
  /// (host tests, unsupported platform, channel error or non-SemVer string).
  static Future<AppVersion?> resolve({
    MethodChannel channel = const MethodChannel(channelName),
  }) async {
    try {
      final raw = await channel.invokeMethod<String>(methodName);
      return AppVersion.tryParse(raw);
    } on Object {
      return null;
    }
  }
}
