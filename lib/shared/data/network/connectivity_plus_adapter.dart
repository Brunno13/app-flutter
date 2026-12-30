import 'package:app_flutter/shared/domain/network/network_connectivity.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Adapter encapsulating `connectivity_plus` behind [NetworkConnectivity].
///
/// Keeps the plugin confined to Data so `shared/domain` stays pure Dart.
class ConnectivityPlusAdapter implements NetworkConnectivity {
  ConnectivityPlusAdapter({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<Set<NetworkInterfaceType>> currentInterfaces() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return mapConnectivityResults(results);
    } on Object {
      return const <NetworkInterfaceType>{};
    }
  }

  @override
  Stream<Set<NetworkInterfaceType>> get onInterfacesChanged =>
      _connectivity.onConnectivityChanged.map(mapConnectivityResults);

  /// Maps raw plugin results into the pure-Dart interface set, omitting
  /// [ConnectivityResult.none].
  static Set<NetworkInterfaceType> mapConnectivityResults(
    List<ConnectivityResult> results,
  ) {
    final mapped = <NetworkInterfaceType>{};
    for (final result in results) {
      switch (result) {
        case ConnectivityResult.wifi:
          mapped.add(NetworkInterfaceType.wifi);
        case ConnectivityResult.mobile:
          mapped.add(NetworkInterfaceType.mobile);
        case ConnectivityResult.ethernet:
          mapped.add(NetworkInterfaceType.ethernet);
        case ConnectivityResult.vpn:
          mapped.add(NetworkInterfaceType.vpn);
        case ConnectivityResult.bluetooth:
        case ConnectivityResult.other:
        case ConnectivityResult.satellite:
          mapped.add(NetworkInterfaceType.other);
        case ConnectivityResult.none:
          break;
      }
    }
    return Set<NetworkInterfaceType>.unmodifiable(mapped);
  }
}
