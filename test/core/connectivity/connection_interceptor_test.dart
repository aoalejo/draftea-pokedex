import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connection_interceptor.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';
import 'package:pokedex/core/network/dio_factory.dart';

/// Adapter falso: cada consulta la resuelve [respond], sin red real.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late StreamController<List<ConnectivityResult>> plugin;
  late ConnectionMonitor monitor;
  late Dio dio;
  late List<bool> changes;
  late StreamSubscription<bool> subscription;

  setUp(() {
    plugin = StreamController<List<ConnectivityResult>>();
    monitor = ConnectionMonitor(
      connectivity: plugin.stream,
      checkConnectivity: () async => [ConnectivityResult.wifi],
    );
    dio = createDio(interceptors: [ConnectionInterceptor(monitor)]);
    changes = [];
    subscription = monitor.changes.listen(changes.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await monitor.dispose();
    await plugin.close();
  });

  void answerWith(Future<ResponseBody> Function(RequestOptions) respond) {
    dio.httpClientAdapter = _FakeAdapter(respond);
  }

  ResponseBody status(int code) => ResponseBody.fromString('{}', code);

  Future<void> goOffline() async {
    plugin.add([ConnectivityResult.none]);
    await pumpEventQueue();
    expect(monitor.isOnline, isFalse);
  }

  Future<void> expectFailedRequest(DioException error) async {
    answerWith((_) => Future.error(error));
    await expectLater(
      dio.get<dynamic>('pokemon/1'),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();
  }

  test('una respuesta 200 deja la red online', () async {
    await goOffline();
    answerWith((_) async => status(200));

    await dio.get<dynamic>('pokemon/1');
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
    expect(changes, [false, true]);
  });

  test('un 304 también cuenta como respuesta correcta', () async {
    await goOffline();
    answerWith((_) async => status(304));

    await dio.get<dynamic>('pokemon/1');
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
  });

  test('un timeout de conexión marca offline', () async {
    await expectFailedRequest(
      DioException.connectionTimeout(
        timeout: const Duration(seconds: 10),
        requestOptions: RequestOptions(path: 'pokemon/1'),
      ),
    );

    expect(monitor.isOnline, isFalse);
  });

  test('un timeout de recepción marca offline', () async {
    await expectFailedRequest(
      DioException.receiveTimeout(
        timeout: const Duration(seconds: 15),
        requestOptions: RequestOptions(path: 'pokemon/1'),
      ),
    );

    expect(monitor.isOnline, isFalse);
  });

  test('un error de conexión marca offline', () async {
    await expectFailedRequest(
      DioException.connectionError(
        reason: 'sin red',
        requestOptions: RequestOptions(path: 'pokemon/1'),
      ),
    );

    expect(monitor.isOnline, isFalse);
  });

  test('un sendTimeout marca offline', () async {
    await expectFailedRequest(
      DioException.sendTimeout(
        timeout: const Duration(seconds: 10),
        requestOptions: RequestOptions(path: 'pokemon/1'),
      ),
    );

    expect(monitor.isOnline, isFalse);
  });

  test('un 404 estando offline pasa a online: el servidor respondió', () async {
    await goOffline();
    answerWith((_) async => status(404));

    await expectLater(
      dio.get<dynamic>('pokemon/1'),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
    expect(changes, [false, true]);
  });

  test('un 500 estando offline también pasa a online', () async {
    await goOffline();
    answerWith((_) async => status(500));

    await expectLater(
      dio.get<dynamic>('pokemon/1'),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();

    expect(monitor.isOnline, isTrue);
  });
}
