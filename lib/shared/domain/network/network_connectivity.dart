/// Coarse OS-reported network interface types.
///
/// An active OS interface never proves that the configured backend API is
/// reachable (for example, mobile data without VPN): callers must pair
/// interface changes with an API reachability probe.
enum NetworkInterfaceType { wifi, mobile, ethernet, vpn, other }

/// Pure Dart port exposing active OS network interfaces and changes.
abstract interface class NetworkConnectivity {
  /// Returns the currently active network interfaces (empty when offline).
  Future<Set<NetworkInterfaceType>> currentInterfaces();

  /// Emits the active set whenever the OS reports a connectivity change.
  Stream<Set<NetworkInterfaceType>> get onInterfacesChanged;
}
