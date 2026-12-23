import 'package:local_auth/local_auth.dart';

/// Thin seam over the local_auth plugin so the Data adapter is unit
/// testable on the host without platform channels.
abstract interface class LocalAuthFacade {
  Future<bool> isDeviceSupported();

  Future<bool> canCheckBiometrics();

  Future<List<BiometricType>> getAvailableBiometrics();

  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  });
}

/// Production facade over the local_auth plugin: the only place of the
/// security feature that touches the plugin for authentication.
class PluginLocalAuthFacade implements LocalAuthFacade {
  const PluginLocalAuthFacade();

  @override
  Future<bool> isDeviceSupported() => LocalAuthentication().isDeviceSupported();

  @override
  Future<bool> canCheckBiometrics() => LocalAuthentication().canCheckBiometrics;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() =>
      LocalAuthentication().getAvailableBiometrics();

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  }) => LocalAuthentication().authenticate(
    localizedReason: localizedReason,
    biometricOnly: biometricOnly,
  );
}
