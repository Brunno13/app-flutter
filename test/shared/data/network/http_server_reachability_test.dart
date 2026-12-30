import 'dart:async';

import 'package:app_flutter/shared/data/network/connectivity_plus_adapter.dart';
import 'package:app_flutter/shared/data/network/http_server_reachability.dart';
import 'package:app_flutter/shared/domain/network/network_connectivity.dart';
import 'package:app_flutter/shared/domain/network/server_reachability.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity implements NetworkConnectivity {
  _FakeConnectivity(this._current);

  Set<NetworkInterfaceType> _current;
  final StreamController<Set<NetworkInterfaceType>> _changes =
      StreamController<Set<NetworkInterfaceType>>.broadcast();

  void emit(Set<NetworkInterfaceType> next) {
    _current = next;
    _changes.add(next);
  }

  @override
  Future<Set<NetworkInterfaceType>> currentInterfaces() async => _current;

  @override
  Stream<Set<NetworkInterfaceType>> get onInterfacesChanged => _changes.stream;

  Future<void> close() => _changes.close();
}

void main() {
  test('maps ConnectivityResult lists onto NetworkInterfaceType sets', () {
    expect(
      ConnectivityPlusAdapter.mapConnectivityResults([ConnectivityResult.none]),
      isEmpty,
    );
    expect(
      ConnectivityPlusAdapter.mapConnectivityResults([
        ConnectivityResult.mobile,
        ConnectivityResult.vpn,
      ]),
      {NetworkInterfaceType.mobile, NetworkInterfaceType.vpn},
    );
    expect(
      ConnectivityPlusAdapter.mapConnectivityResults([
        ConnectivityResult.wifi,
        ConnectivityResult.ethernet,
        ConnectivityResult.bluetooth,
      ]),
      {
        NetworkInterfaceType.wifi,
        NetworkInterfaceType.ethernet,
        NetworkInterfaceType.other,
      },
    );
  });

  test('reuses positive probe inside TTL unless forced', () async {
    var clock = DateTime.utc(2026, 12, 30, 12);
    var probes = 0;
    final monitor = HttpServerReachability(
      probe: () async {
        probes++;
        return true;
      },
      ttl: const Duration(seconds: 30),
      idleCheckInterval: null,
      now: () => clock,
    );
    addTearDown(monitor.dispose);

    expect(await monitor.check(), isTrue);
    expect(monitor.state, ReachabilityState.online);
    expect(probes, 1);

    clock = clock.add(const Duration(seconds: 10));
    expect(await monitor.check(), isTrue);
    expect(probes, 1);

    expect(await monitor.check(force: true), isTrue);
    expect(probes, 2);

    clock = clock.add(const Duration(seconds: 31));
    expect(await monitor.check(), isTrue);
    expect(probes, 3);
  });

  test(
    'debounces 5G -> Wi-Fi and 5G -> VPN handoffs in foreground only',
    () async {
      final connectivity = _FakeConnectivity({NetworkInterfaceType.mobile});
      addTearDown(connectivity.close);
      var probes = 0;
      var online = false;
      final probeEvents = <bool>[];
      final monitor = HttpServerReachability(
        probe: () async {
          probes++;
          return online;
        },
        connectivity: connectivity,
        debounce: const Duration(milliseconds: 30),
        idleCheckInterval: null,
      );
      addTearDown(monitor.dispose);
      final sub = monitor.onProbeSucceeded.listen(probeEvents.add);
      addTearDown(sub.cancel);

      await pumpEventQueue();
      monitor.reportUnreachable();
      expect(monitor.isOffline, isTrue);

      // 5G -> Wi-Fi burst settles into one probe.
      online = true;
      connectivity.emit({
        NetworkInterfaceType.mobile,
        NetworkInterfaceType.wifi,
      });
      connectivity.emit({NetworkInterfaceType.wifi});
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(probes, 1);
      expect(monitor.state, ReachabilityState.online);
      expect(probeEvents, [true]);

      // While paused, interface changes do not trigger probes until resume.
      monitor.setForeground(false);
      connectivity.emit({
        NetworkInterfaceType.mobile,
        NetworkInterfaceType.vpn,
      });
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(probes, 1);

      monitor.setForeground(true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(probes, 2);
    },
  );

  test('deduplicates concurrent probes (single-flight)', () async {
    final gate = Completer<bool>();
    var probes = 0;
    final monitor = HttpServerReachability(
      probe: () {
        probes++;
        return gate.future;
      },
      idleCheckInterval: null,
    );
    addTearDown(monitor.dispose);

    final first = monitor.check(force: true);
    final second = monitor.check(force: true);
    await pumpEventQueue();
    expect(probes, 1);
    gate.complete(true);
    expect(await Future.wait([first, second]), [true, true]);
  });

  test('idle timer runs only in foreground when offline or pending', () async {
    var probes = 0;
    final monitor = HttpServerReachability(
      probe: () async {
        probes++;
        return false;
      },
      idleCheckInterval: const Duration(milliseconds: 35),
    );
    addTearDown(monitor.dispose);

    // Unknown + no pending work -> no timer ticks.
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(probes, 0);

    // Pending work enables foreground polling.
    monitor.setPendingWork(true);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(probes, greaterThanOrEqualTo(1));

    // Going to background stops polling immediately.
    monitor.setForeground(false);
    final pausedCount = probes;
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(probes, pausedCount);
  });

  test('discards the result of a probe from the previous interface', () async {
    final connectivity = _FakeConnectivity({NetworkInterfaceType.mobile});
    final oldNetwork = Completer<bool>();
    var probes = 0;
    final monitor = HttpServerReachability(
      probe: () => ++probes == 1 ? oldNetwork.future : Future.value(false),
      connectivity: connectivity,
      debounce: Duration.zero,
      idleCheckInterval: null,
    );
    addTearDown(connectivity.close);
    addTearDown(monitor.dispose);

    final stale = monitor.check(force: true);
    connectivity.emit({NetworkInterfaceType.wifi});
    await pumpEventQueue();
    expect(probes, 1);

    oldNetwork.complete(true);
    expect(await stale, isFalse);
    await pumpEventQueue();
    expect(probes, 2);
    expect(monitor.state, ReachabilityState.offline);
  });
}
