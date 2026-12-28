import 'package:app_flutter/shared/data/platform/app_version_reader.dart';
import 'package:app_flutter/shared/domain/version/app_version.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DeviceAppVersion.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('resolves a valid installed SemVer string', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, DeviceAppVersion.methodName);
          return '1.1.0';
        });

    expect(await DeviceAppVersion.resolve(), const AppVersion(1, 1, 0));
  });

  test('returns null on invalid version, null or channel error', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => '1.1');
    expect(await DeviceAppVersion.resolve(), isNull);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
    expect(await DeviceAppVersion.resolve(), isNull);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );
    expect(await DeviceAppVersion.resolve(), isNull);
  });
}
