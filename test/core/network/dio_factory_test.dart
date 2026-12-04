import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/network/dio_factory.dart';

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

class _NoopInterceptor extends Interceptor {}

void main() {
  group('createDio', () {
    test('usa la base de la PokéAPI y los timeouts de D6', () {
      final dio = createDio();

      expect(dio.options.baseUrl, 'https://pokeapi.co/api/v2/');
      expect(dio.options.connectTimeout, const Duration(seconds: 10));
      expect(dio.options.receiveTimeout, const Duration(seconds: 15));
    });

    test('acepta los 2xx y el 304, y rechaza el resto', () {
      final validate = createDio().options.validateStatus;

      expect(validate(200), isTrue);
      expect(validate(204), isTrue);
      expect(validate(299), isTrue);
      expect(validate(304), isTrue);
      expect(validate(404), isFalse);
      expect(validate(500), isFalse);
      expect(validate(null), isFalse);
    });

    test('agrega los interceptores recibidos, en orden', () {
      final first = _NoopInterceptor();
      final second = _NoopInterceptor();

      final dio = createDio(interceptors: [first, second]);

      expect(dio.interceptors, containsAllInOrder([first, second]));
    });

    test('un 304 no lanza y llega como respuesta', () async {
      final dio = createDio()
        ..httpClientAdapter = _FakeAdapter([ResponseBody.fromString('', 304)]);

      final response = await dio.get<dynamic>('pokemon/25/');

      expect(response.statusCode, 304);
    });

    test('un 404 sí lanza DioException', () async {
      final dio = createDio()
        ..httpClientAdapter = _FakeAdapter([
          ResponseBody.fromString('{}', 404),
        ]);

      expect(
        () => dio.get<dynamic>('pokemon/0/'),
        throwsA(isA<DioException>()),
      );
    });
  });
}
