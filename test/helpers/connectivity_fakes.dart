import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';

/// Monitor sin plugin real: el test controla la red con [plugin].
class FakeConnectivity {
  FakeConnectivity({bool online = true})
    : plugin = StreamController<List<ConnectivityResult>>.broadcast() {
    monitor = ConnectionMonitor(
      connectivity: plugin.stream,
      checkConnectivity: () async => [
        online ? ConnectivityResult.wifi : ConnectivityResult.none,
      ],
    );
    cubit = ConnectivityCubit(monitor: monitor);
  }

  final StreamController<List<ConnectivityResult>> plugin;
  late final ConnectionMonitor monitor;
  late final ConnectivityCubit cubit;

  /// Simula que el plugin ve (o no ve) red y espera a que llegue al Cubit.
  Future<void> setOnline(bool online) async {
    plugin.add([online ? ConnectivityResult.wifi : ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> dispose() async {
    await cubit.close();
    await monitor.dispose();
    await plugin.close();
  }
}

/// Cubit de conectividad con red, para armar páginas en los tests.
ConnectivityCubit onlineConnectivityCubit() => FakeConnectivity().cubit;
