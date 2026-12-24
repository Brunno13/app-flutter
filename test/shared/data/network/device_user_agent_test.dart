import 'package:app_flutter/shared/data/network/device_user_agent.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeviceUserAgent.format', () {
    test('formats iOS physical custom name and simulator name', () {
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'iOS',
            osVersion: '27.2',
            deviceName: 'iPhone de Brunno',
            model: 'iPhone17,1',
          ),
        ),
        'iPhone de Brunno (iOS 27.2)',
      );
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'iOS',
            osVersion: '27.2',
            deviceName: 'iPhone 17',
            model: 'arm64',
            isSimulator: true,
          ),
        ),
        'iPhone 17 Simulator (iOS 27.2)',
      );
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'iOS',
            osVersion: '27.2',
            deviceName: 'iPhone 17 Simulator',
            isSimulator: true,
          ),
        ),
        'iPhone 17 Simulator (iOS 27.2)',
      );
    });

    test('falls back to readable model when iOS 16+ hides device name', () {
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'iOS',
            osVersion: '18.2',
            deviceName: 'iPhone',
            model: 'iPhone17,1',
          ),
        ),
        'iPhone 16 Pro (iOS 18.2)',
      );
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'iOS',
            osVersion: '27.2',
            deviceName: 'iPhone',
            model: 'iPhone18,1',
          ),
        ),
        'iPhone18,1 (iOS 27.2)',
      );
    });

    test('formats Android device name, manufacturer fallback and emulator', () {
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'Android',
            osVersion: '15',
            deviceName: 'Pixel 9',
            manufacturer: 'Google',
            model: 'Pixel 9',
          ),
        ),
        'Pixel 9 (Android 15)',
      );
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'Android',
            osVersion: '14',
            manufacturer: 'Samsung',
            model: 'SM-S928B',
          ),
        ),
        'Samsung SM-S928B (Android 14)',
      );
      expect(
        DeviceUserAgent.format(
          const DeviceDescriptor(
            platform: 'Android',
            osVersion: '15',
            manufacturer: 'Google',
            model: 'Pixel 9',
            isSimulator: true,
          ),
        ),
        'Google Pixel 9 Emulator (Android 15)',
      );
    });
  });

  group('DeviceUserAgent.sanitize', () {
    test('transliterates accents and strips emojis and control characters', () {
      expect(
        DeviceUserAgent.sanitize('iPhone de João 📱\r\n(iOS\t27.2)'),
        'iPhone de Joao (iOS 27.2)',
      );
      expect(DeviceUserAgent.sanitize('   \r\n\t   '), 'AppFlutter');
    });

    test('truncates long values to at most 256 printable ASCII characters', () {
      final veryLong = 'A' * 320;
      final sanitized = DeviceUserAgent.sanitize(veryLong);
      expect(sanitized.length, DeviceUserAgent.maxLength);
      expect(sanitized, 'A' * 256);
    });
  });

  group('DeviceUserAgent.resolve', () {
    const channel = MethodChannel(DeviceUserAgent.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('resolves and formats map returned by native channel', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getDeviceInfo');
        return <String, Object?>{
          'platform': 'iOS',
          'osVersion': '27.2',
          'deviceName': 'iPhone de Brunno',
          'model': 'iPhone17,1',
          'isSimulator': false,
        };
      });

      expect(
        await DeviceUserAgent.resolve(channel: channel),
        'iPhone de Brunno (iOS 27.2)',
      );
    });

    test(
      'returns null on null payload, empty map or platform errors',
      () async {
        messenger.setMockMethodCallHandler(channel, (_) async => null);
        expect(await DeviceUserAgent.resolve(channel: channel), isNull);

        messenger.setMockMethodCallHandler(
          channel,
          (_) async => <String, Object?>{},
        );
        expect(await DeviceUserAgent.resolve(channel: channel), isNull);

        messenger.setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );
        expect(await DeviceUserAgent.resolve(channel: channel), isNull);
      },
    );
  });
}
