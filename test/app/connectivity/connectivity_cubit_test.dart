import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';

void main() {
  late StreamController<List<ConnectivityResult>> plugin;
  late ConnectionMonitor monitor;

  setUp(() {
    plugin = StreamController<List<ConnectivityResult>>();
    monitor = ConnectionMonitor(
      connectivity: plugin.stream,
      checkConnectivity: () async => [ConnectivityResult.wifi],
    );
  });

  tearDown(() async {
    await monitor.dispose();
    await plugin.close();
  });

  Future<void> settle() => pumpEventQueue();

  Future<void> pluginSaysNoNetwork() async {
    plugin.add([ConnectivityResult.none]);
    await settle();
  }

  Future<void> pluginSaysWifi() async {
    plugin.add([ConnectivityResult.wifi]);
    await settle();
  }

  blocTest<ConnectivityCubit, ConnectivityState>(
    'arranca en Online sin emitir nada',
    build: () => ConnectivityCubit(monitor: monitor),
    expect: () => <ConnectivityState>[],
    verify: (cubit) => expect(cubit.state, const ConnectivityOnline()),
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'si el estado inicial del plugin es none, termina en Offline',
    build: () {
      final noNetwork = ConnectionMonitor(
        connectivity: const Stream<List<ConnectivityResult>>.empty(),
        checkConnectivity: () async => [ConnectivityResult.none],
      );
      addTearDown(noNetwork.dispose);
      return ConnectivityCubit(monitor: noNetwork);
    },
    act: (_) => settle(),
    expect: () => [const ConnectivityOffline()],
  );

  test(
    'un monitor que ya está offline antes de crear el Cubit da Offline inicial',
    () async {
      final noNetwork = ConnectionMonitor(
        connectivity: const Stream<List<ConnectivityResult>>.empty(),
        checkConnectivity: () async => [ConnectivityResult.none],
      );
      addTearDown(noNetwork.dispose);
      await settle();

      final cubit = ConnectivityCubit(monitor: noNetwork);
      addTearDown(cubit.close);

      expect(cubit.state, const ConnectivityOffline());
    },
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Online pasa a Offline cuando el plugin no ve red',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) => pluginSaysNoNetwork(),
    expect: () => [const ConnectivityOffline()],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Online pasa a Offline cuando una consulta falla por red',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) async {
      monitor.reportNetworkFailure();
      await settle();
    },
    expect: () => [const ConnectivityOffline()],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Offline pasa a Restored cuando el plugin ve red',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) async {
      await pluginSaysNoNetwork();
      await pluginSaysWifi();
    },
    expect: () => [const ConnectivityOffline(), const ConnectivityRestored()],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Offline pasa a Restored cuando una consulta responde bien',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) async {
      monitor.reportNetworkFailure();
      await settle();
      monitor.reportSuccessfulResponse();
      await settle();
    },
    expect: () => [const ConnectivityOffline(), const ConnectivityRestored()],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Restored pasa a Online con acknowledge (tocar Actualizar)',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (cubit) async {
      await pluginSaysNoNetwork();
      await pluginSaysWifi();
      cubit.acknowledge();
    },
    expect: () => [
      const ConnectivityOffline(),
      const ConnectivityRestored(),
      const ConnectivityOnline(),
    ],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'Restored vuelve a Offline si se corta otra vez',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) async {
      await pluginSaysNoNetwork();
      await pluginSaysWifi();
      await pluginSaysNoNetwork();
    },
    expect: () => [
      const ConnectivityOffline(),
      const ConnectivityRestored(),
      const ConnectivityOffline(),
    ],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'un refresco que responde bien desde Offline recorre Restored y luego Online',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (cubit) async {
      await pluginSaysNoNetwork();
      monitor.reportSuccessfulResponse();
      await settle();
      cubit.acknowledge();
    },
    expect: () => [
      const ConnectivityOffline(),
      const ConnectivityRestored(),
      const ConnectivityOnline(),
    ],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'acknowledge en Online no emite nada',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (cubit) => cubit.acknowledge(),
    expect: () => <ConnectivityState>[],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'acknowledge en Offline no emite nada porque la red sigue caída',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (cubit) async {
      await pluginSaysNoNetwork();
      cubit.acknowledge();
    },
    expect: () => [const ConnectivityOffline()],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'una señal de red buena en Online no emite nada',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (_) async {
      await pluginSaysWifi();
      monitor.reportSuccessfulResponse();
      await settle();
    },
    expect: () => <ConnectivityState>[],
  );

  blocTest<ConnectivityCubit, ConnectivityState>(
    'dejar de escuchar la red al cerrarse',
    build: () => ConnectivityCubit(monitor: monitor),
    act: (cubit) async {
      await cubit.close();
      await pluginSaysNoNetwork();
    },
    expect: () => <ConnectivityState>[],
  );
}
