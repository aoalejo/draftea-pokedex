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
    monitor = ConnectionMonitor(connectivity: plugin.stream);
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

  test('dispose cierra changes', () async {
    await monitor.dispose();

    await expectLater(monitor.changes, emitsDone);
  });
}
