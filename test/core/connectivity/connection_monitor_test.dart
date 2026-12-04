import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';

void main() {
  late StreamController<List<ConnectivityResult>> plugin;
  late ConnectionMonitor monitor;
  late List<bool> changes;
  late StreamSubscription<bool> subscription;

  setUp(() {
    plugin = StreamController<List<ConnectivityResult>>();
    monitor = ConnectionMonitor(
      connectivity: plugin.stream,
      checkConnectivity: () async => [ConnectivityResult.wifi],
    );
    changes = [];
    subscription = monitor.changes.listen(changes.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await monitor.dispose();
    await plugin.close();
  });

  test('arranca online y no emite nada hasta que cambie', () async {
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
    expect(changes, isEmpty);
  });

  test('el plugin sin red pasa a offline y con red vuelve a online', () async {
    plugin.add([ConnectivityResult.none]);
    await pumpEventQueue();
    plugin.add([ConnectivityResult.wifi]);
    await pumpEventQueue();

    expect(changes, [false, true]);
    expect(monitor.isOnline, isTrue);
  });

  test('cualquier resultado distinto de none cuenta como red', () async {
    plugin.add([ConnectivityResult.none]);
    await pumpEventQueue();
    plugin.add([ConnectivityResult.none, ConnectivityResult.mobile]);
    await pumpEventQueue();

    expect(changes, [false, true]);
  });

  test('no repite un valor ya emitido', () async {
    plugin.add([ConnectivityResult.wifi]);
    plugin.add([ConnectivityResult.mobile]);
    monitor.reportSuccessfulResponse();
    await pumpEventQueue();

    expect(changes, isEmpty);
  });

  test('una falla de red pasa a offline y una respuesta a online', () async {
    monitor.reportNetworkFailure();
    monitor.reportNetworkFailure();
    monitor.reportSuccessfulResponse();
    await pumpEventQueue();

    expect(changes, [false, true]);
  });

  test('gana la última señal, venga del plugin o de una consulta', () async {
    plugin.add([ConnectivityResult.none]);
    await pumpEventQueue();
    monitor.reportSuccessfulResponse();
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
    expect(changes, [false, true]);
  });

  test('al iniciar, sin red en el plugin arranca offline', () async {
    final offline = ConnectionMonitor(
      connectivity: const Stream<List<ConnectivityResult>>.empty(),
      checkConnectivity: () async => [ConnectivityResult.none],
    );
    final emitted = <bool>[];
    final sub = offline.changes.listen(emitted.add);

    await pumpEventQueue();

    expect(offline.isOnline, isFalse);
    expect(emitted, [false]);
    await sub.cancel();
    await offline.dispose();
  });

  test('al iniciar, con red en el plugin no emite nada', () async {
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
    expect(changes, isEmpty);
  });

  test('si el plugin falla al iniciar, queda online sin romper', () async {
    final failing = ConnectionMonitor(
      connectivity: const Stream<List<ConnectivityResult>>.empty(),
      checkConnectivity: () => Future.error(StateError('plugin roto')),
    );
    await pumpEventQueue();

    expect(failing.isOnline, isTrue);
    await failing.dispose();
  });

  test('dispose cierra changes', () async {
    await monitor.dispose();

    await expectLater(monitor.changes, emitsDone);
  });
}
