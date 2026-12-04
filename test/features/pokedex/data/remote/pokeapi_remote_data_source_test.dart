import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';

import '../../../../helpers/fake_http_adapter.dart';
import '../../../../helpers/fixture.dart';

PokeApiRemoteDataSource _source(FakeHttpAdapter adapter) {
  final dio = createDio()..httpClientAdapter = adapter;
  return PokeApiRemoteDataSource(dio);
}

DioException _dioError(RequestOptions options, DioExceptionType type) {
  return DioException(requestOptions: options, type: type);
}

void main() {
  group('PokeApiRemoteDataSource.fetchPage', () {
    test('pide 30 ítems desde el offset 0', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(fixture('pokemon_page_offset0_limit30.json')),
      );

      await _source(adapter).fetchPage(0);

      expect(
        adapter.requests.single.uri.toString(),
        'https://pokeapi.co/api/v2/pokemon?offset=0&limit=30',
      );
    });

    test(
      'pide solo 5 ítems en el offset 1020 para no pasar del #1025',
      () async {
        final adapter = FakeHttpAdapter(
          (_) => jsonResponse(fixture('pokemon_page_offset1020_limit5.json')),
        );

        await _source(adapter).fetchPage(1020);

        expect(
          adapter.requests.single.uri.toString(),
          'https://pokeapi.co/api/v2/pokemon?offset=1020&limit=5',
        );
      },
    );

    test('devuelve la página parseada con su max-age y su etag', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(
          fixture('pokemon_page_offset0_limit30.json'),
          headers: {'cache-control': 'public, max-age=3600', 'etag': 'W/"abc"'},
        ),
      );

      final remote = await _source(adapter).fetchPage(0);

      expect(remote.page.offset, 0);
      expect(remote.page.items, hasLength(30));
      expect(remote.maxAgeSeconds, 3600);
      expect(remote.etag, 'W/"abc"');
    });

    test('usa 86400 segundos de max-age si la API no lo envía', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(fixture('pokemon_page_offset0_limit30.json')),
      );

      final remote = await _source(adapter).fetchPage(0);

      expect(remote.maxAgeSeconds, 86400);
      expect(remote.etag, isNull);
    });

    test('un 404 es NotFoundFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('{}', status: 404));

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('otro status de error es UnexpectedFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('{}', status: 500));

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('sin conexión es NetworkFailure', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.connectionError(
          requestOptions: options,
          reason: 'sin red',
        ),
      );

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('un timeout de recepción es NetworkFailure', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 15),
          requestOptions: options,
        ),
      );

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('un timeout de conexión es NetworkFailure', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.connectionTimeout(
          timeout: const Duration(seconds: 10),
          requestOptions: options,
        ),
      );

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('un JSON que no cumple el contrato es UnexpectedFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('{"count": 1351}'));

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('un cuerpo que no es JSON es UnexpectedFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('<html>'));

      await expectLater(
        _source(adapter).fetchPage(0),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test(
      'un error sin respuesta que no es de red es UnexpectedFailure',
      () async {
        final adapter = FakeHttpAdapter(
          (options) => throw _dioError(options, DioExceptionType.cancel),
        );

        await expectLater(
          _source(adapter).fetchPage(0),
          throwsA(isA<UnexpectedFailure>()),
        );
      },
    );
  });

  group('PokeApiRemoteDataSource.fetchDetail', () {
    test('pide pokemon/{id}/', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(fixture('pokemon_25.json')),
      );

      await _source(adapter).fetchDetail(25);

      expect(
        adapter.requests.single.uri.toString(),
        'https://pokeapi.co/api/v2/pokemon/25/',
      );
    });

    test('devuelve el detalle parseado con su max-age y su etag', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(
          fixture('pokemon_25.json'),
          headers: {'cache-control': 'public, max-age=3600', 'etag': 'W/"d"'},
        ),
      );

      final remote = await _source(adapter).fetchDetail(25);

      expect(remote.detail.id, 25);
      expect(remote.detail.name, 'pikachu');
      expect(remote.maxAgeSeconds, 3600);
      expect(remote.etag, 'W/"d"');
    });

    test('usa 86400 segundos de max-age si la API no lo envía', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(fixture('pokemon_25.json')),
      );

      final remote = await _source(adapter).fetchDetail(25);

      expect(remote.maxAgeSeconds, 86400);
      expect(remote.etag, isNull);
    });

    test('un 404 es NotFoundFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('{}', status: 404));

      await expectLater(
        _source(adapter).fetchDetail(99999),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('sin conexión es NetworkFailure', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.connectionError(
          requestOptions: options,
          reason: 'sin red',
        ),
      );

      await expectLater(
        _source(adapter).fetchDetail(25),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('un JSON sin los campos del detalle es UnexpectedFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('{"id": 25}'));

      await expectLater(
        _source(adapter).fetchDetail(25),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('un cuerpo que no es un objeto JSON es UnexpectedFailure', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse('[]'));

      await expectLater(
        _source(adapter).fetchDetail(25),
        throwsA(isA<UnexpectedFailure>()),
      );
    });
  });
}
