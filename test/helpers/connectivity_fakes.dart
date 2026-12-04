import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';

/// Monitor sin plugin real: el test controla la red con [setOnline].
class FakeConnectivity {
  FakeConnectivity({bool online = true})
    : _plugin = StreamController<List<ConnectivityResult>>.broadcast() {
    monitor = ConnectionMonitor(
      connectivity: _plugin.stream,
      checkConnectivity: () async => [
        online ? ConnectivityResult.wifi : ConnectivityResult.none,
      ],
    );
    cubit = ConnectivityCubit(monitor: monitor);
  }

  final StreamController<List<ConnectivityResult>> _plugin;
  late final ConnectionMonitor monitor;
  late final ConnectivityCubit cubit;

  /// Simula que el plugin ve (o no ve) red. El Cubit se entera en el próximo pump.
  void setOnline(bool online) {
    _plugin.add([online ? ConnectivityResult.wifi : ConnectivityResult.none]);
  }

  Future<void> dispose() async {
    await cubit.close();
    await monitor.dispose();
    await _plugin.close();
  }
}

/// Cubit de conectividad con red, para armar páginas en los tests.
ConnectivityCubit onlineConnectivityCubit() => FakeConnectivity().cubit;
