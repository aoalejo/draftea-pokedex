import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/core/network/network_log_interceptor.dart';

/// Adapter falso: devuelve las respuestas en orden, sin red real.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._responses);

  final List<ResponseBody> _responses;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _responses.removeAt(0);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dioWith(NetworkLogInterceptor interceptor, List<ResponseBody> responses) {
  return createDio(interceptors: [interceptor])
    ..httpClientAdapter = _FakeAdapter(responses);
}

void main() {
  group('NetworkLogInterceptor', () {
    test('empieza con los contadores en cero', () {
      final interceptor = NetworkLogInterceptor();

      expect(interceptor.totalBytes, 0);
      expect(interceptor.notModifiedCount, 0);
    });

    test('suma los bytes del cuerpo cuando no hay Content-Length', () async {
      final interceptor = NetworkLogInterceptor();
      final dio = _dioWith(interceptor, [
        ResponseBody.fromString('{"a":1}', 200),
      ]);

      await dio.get<dynamic>('pokemon/1/');

      // jsonEncode de {"a":1} son 7 bytes.
      expect(interceptor.totalBytes, 7);
      expect(interceptor.notModifiedCount, 0);
    });

    test('usa Content-Length cuando la respuesta lo trae', () async {
      final interceptor = NetworkLogInterceptor();
      final dio = _dioWith(interceptor, [
        ResponseBody.fromString(
          '{"a":1}',
          200,
          headers: {
            'content-length': ['123'],
          },
        ),
      ]);

      await dio.get<dynamic>('pokemon/1/');

      expect(interceptor.totalBytes, 123);
    });

    test('cuenta los 304 sin sumar bytes del cuerpo vacío', () async {
      final interceptor = NetworkLogInterceptor();
      final dio = _dioWith(interceptor, [
        ResponseBody.fromString('{"a":1}', 200),
        ResponseBody.fromString('', 304),
        ResponseBody.fromString('', 304),
      ]);

      await dio.get<dynamic>('pokemon/1/');
      await dio.get<dynamic>('pokemon/1/');
      await dio.get<dynamic>('pokemon/1/');

      expect(interceptor.notModifiedCount, 2);
      expect(interceptor.totalBytes, 7);
    });
  });
}
