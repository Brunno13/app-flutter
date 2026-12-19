import 'package:app_flutter/app/environment/app_environment.dart';

/// Non-sensitive application configuration for one environment and fork.
///
/// Values arrive as compile-time definitions (`--dart-define` or
/// `--dart-define-from-file`) so each fork can target its own Quarkus API
/// without code changes. Secrets never belong here; they are reserved for
/// platform secure storage in later phases.
class AppConfig {
  /// Builds the configuration, rejecting malformed values instead of falling
  /// back silently to another environment or endpoint.
  factory AppConfig({required AppEnvironment environment, String? apiBaseUrl}) {
    final trimmed = apiBaseUrl?.trim() ?? '';

    if (trimmed.isEmpty) {
      // No endpoint configured yet: the app runs without a backend until a
      // homologated contract provides one. This state is explicit, not a
      // fallback.
      return AppConfig._(environment: environment);
    }

    // Check the original authority before Uri normalizes escapes and ports.
    final validFormat = _endpoint.hasMatch(trimmed);
    final uri = Uri.tryParse(trimmed);
    if (!validFormat ||
        uri == null ||
        !_validHost(uri.host) ||
        uri.port < 1 ||
        uri.port > 65535) {
      throw StateError(
        'Invalid API_BASE_URL. Use a valid host and optional port and path '
        'without credentials, query or fragment.',
      );
    }

    if (uri.scheme != 'https' &&
        !(environment == AppEnvironment.staging &&
            _localHosts.contains(uri.host))) {
      throw StateError(
        'API_BASE_URL requires HTTPS except for local staging endpoints.',
      );
    }

    return AppConfig._(environment: environment, apiBaseUrl: uri);
  }

  AppConfig._({required this.environment, this.apiBaseUrl});

  static const _localHosts = {'localhost', '127.0.0.1', '::1'};
  static final _endpoint = RegExp(
    r'^https?://(?:[a-z0-9.-]+|\[[a-f0-9:.]+\])(?::[0-9]{1,5})?'
    r'(?:/[^\s\\?#]*)?$',
    caseSensitive: false,
  );
  static final _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');

  static bool _validHost(String host) {
    // Uri has already checked bracketed IPv6 literals.
    if (host.contains(':')) return true;
    if (host.length > 253) return false;
    final labels = host.split('.');
    if (!labels.every(_label.hasMatch)) return false;
    if (RegExp(r'^[0-9.]+$').hasMatch(host)) {
      return labels.length == 4 &&
          labels.every(
            (label) =>
                label.length <= 3 &&
                int.parse(label) <= 255 &&
                (label == '0' || !label.startsWith('0')),
          );
    }
    return true;
  }

  /// Reads the compile-time configuration for [environment].
  factory AppConfig.fromDefines(AppEnvironment environment) {
    return AppConfig(
      environment: environment,
      apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    );
  }

  /// Environment this configuration belongs to.
  final AppEnvironment environment;

  /// Quarkus API base URL, or `null` while no endpoint is configured.
  final Uri? apiBaseUrl;

  @override
  String toString() =>
      'AppConfig(environment: $environment, configured: ${apiBaseUrl != null})';
}
