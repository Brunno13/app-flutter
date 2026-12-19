import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig', () {
    test('keeps the environment and stays explicitly unconfigured', () {
      final config = AppConfig(environment: AppEnvironment.staging);

      expect(config.environment, AppEnvironment.staging);
      expect(config.apiBaseUrl, isNull);
    });

    test('treats a blank definition as not configured', () {
      final config = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: '   ',
      );

      expect(config.environment, AppEnvironment.production);
      expect(config.apiBaseUrl, isNull);
    });

    test('accepts an absolute http endpoint', () {
      final config = AppConfig(
        environment: AppEnvironment.staging,
        apiBaseUrl: 'http://localhost:8080',
      );

      expect(config.apiBaseUrl, Uri.parse('http://localhost:8080'));
    });

    test('accepts an absolute https endpoint', () {
      final config = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: 'https://api.example.org',
      );

      expect(config.apiBaseUrl, Uri.parse('https://api.example.org'));
    });

    test('trims surrounding whitespace', () {
      final config = AppConfig(
        environment: AppEnvironment.staging,
        apiBaseUrl: '  https://api.example.org  ',
      );

      expect(config.apiBaseUrl, Uri.parse('https://api.example.org'));
    });

    for (final invalid in [
      'http://api.example.org',
      'http://localhost:8080',
      'https://bad host',
      'https://bad%20host',
      'https://-bad.example',
      'https://bad..example',
      'https://256.0.0.1',
      'https://127.1',
      'https://api.example.org:0',
      'https://api.example.org:',
      'https://api.example.org:65536',
      'https://api.example.org:99999',
      'https://user@example.org',
      'https://@example.org',
      'https://example.org?key=value',
      'https://example.org#fragment',
      'not a url',
      '/relative/path',
      'ftp://api.example.org',
      'https://',
      'http://',
    ]) {
      test('rejects the malformed endpoint "$invalid" without fallback', () {
        expect(
          () => AppConfig(
            environment: AppEnvironment.production,
            apiBaseUrl: invalid,
          ),
          throwsStateError,
        );
      });
    }

    test('HTTP is restricted to local staging hosts', () {
      for (final host in ['localhost', '127.0.0.1', '[::1]']) {
        final url = 'http://$host:8080/api';
        expect(
          AppConfig(
            environment: AppEnvironment.staging,
            apiBaseUrl: url,
          ).apiBaseUrl,
          Uri.parse(url),
        );
      }
      for (final host in [
        'localhost.example.org',
        '192.168.1.1',
        'example.org',
      ]) {
        expect(
          () => AppConfig(
            environment: AppEnvironment.staging,
            apiBaseUrl: 'http://$host',
          ),
          throwsStateError,
        );
      }
    });

    test('accepts an HTTPS base path with the highest valid port', () {
      const url = 'https://api.example.org:65535/v1/';
      final config = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: url,
      );
      expect(config.apiBaseUrl, Uri.parse(url));
    });

    test('fromDefines reads the build setting', () {
      const value = String.fromEnvironment('API_BASE_URL');
      final config = AppConfig.fromDefines(AppEnvironment.production);
      expect(config.environment, AppEnvironment.production);
      expect(
        config.apiBaseUrl,
        value.trim().isEmpty ? isNull : Uri.parse(value.trim()),
      );
    });

    test('diagnostics omit the endpoint and invalid input', () {
      final config = AppConfig(
        environment: AppEnvironment.staging,
        apiBaseUrl: 'https://api.example.org',
      );
      expect(config.toString(), contains('staging'));
      expect(config.toString(), contains('configured: true'));
      expect(config.toString(), isNot(contains('example.org')));
      expect(
        () => AppConfig(
          environment: AppEnvironment.production,
          apiBaseUrl: 'https://example.org?code=private',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            isNot(contains('private')),
          ),
        ),
      );
    });
  });
}
