/// Biometric capability of the device under the strict rule of the security
/// screen: only a device with biometric hardware, an enabled biometric check
/// and at least one enrolled biometric is [available].
enum BiometricAvailability {
  /// Hardware, check and at least one enrolled biometric are present.
  available,

  /// The device has no usable biometric hardware.
  noHardware,

  /// The device supports biometrics but none is enrolled.
  notEnrolled,

  /// The availability query failed; the state cannot be trusted.
  queryFailed,
}
