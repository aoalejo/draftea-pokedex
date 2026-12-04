import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
import 'package:pokedex/features/pokedex/data/local/pokemon_local_data_source.dart';
import 'package:pokedex/features/pokedex/data/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

import '../../../helpers/fake_http_adapter.dart';
import '../../../helpers/fixture.dart';

final _now = DateTime.utc(2026, 12, 4, 12);
const _etag = 'W/"abc"';

late Directory _hiveDir;
late PokemonLocalDataSource _local;
late FakeHttpAdapter _adapter;

typedef _Built = PokemonRepositoryImpl;

/// Repositorio real con caché en Hive (directorio temporal) y red falsa.
_Built _build(ResponseBody Function(RequestOptions) handler) {
  _adapter = FakeHttpAdapter(handler);
  final dio = createDio()..httpClientAdapter = _adapter;
  return PokemonRepositoryImpl(
    remote: PokeApiRemoteDataSource(dio),
    now: () => _now,
    local: _local,
    isWeb: false,
  );
}

CacheEntry _pageEntry({required DateTime fetchedAt, int maxAge = 86400}) {
  final page = PokemonPageDto.fromApi(
    jsonDecode(fixture('pokemon_page_offset0_limit30.json'))
        as Map<String, dynamic>,
    0,
  );
  return CacheEntry(
    schemaVersion: cacheSchemaVersion,
    fetchedAt: fetchedAt,
    maxAgeSeconds: maxAge,
    etag: _etag,
    payload: PokemonPageDto.toCacheJson(page),
  );
}

CacheEntry _detailEntry({required DateTime fetchedAt}) {
  final detail = PokemonDetailDto.fromApi(
    jsonDecode(fixture('pokemon_25.json')) as Map<String, dynamic>,
  );
  return CacheEntry(
    schemaVersion: cacheSchemaVersion,
    fetchedAt: fetchedAt,
    maxAgeSeconds: 86400,
    etag: _etag,
    payload: PokemonDetailDto.toCacheJson(detail),
  );
}

void main() {
  setUp(() async {
    _hiveDir = Directory.systemTemp.createTempSync('hive_repo_test');
    Hive.init(_hiveDir.path);
    final pages = await Hive.openBox<String>(
      PokemonLocalDataSource.pagesBoxName,
    );
    final details = await Hive.openBox<String>(
      PokemonLocalDataSource.detailsBoxName,
    );
    _local = PokemonLocalDataSource(pagesBox: pages, detailsBox: details);
  });

  tearDown(() async {
    await Hive.close();
    _hiveDir.deleteSync(recursive: true);
  });

  group('PokemonRepositoryImpl.watchPage con caché', () {
    test('un dato vigente se entrega sin consultar la red', () async {
      await _local.writePage(
        0,
        _pageEntry(fetchedAt: _now.subtract(const Duration(hours: 1))),
      );
      final repo = _build(
        (_) => jsonResponse(fixture('pokemon_page_offset0_limit30.json')),
      );

      final emitted = await repo.watchPage(0).toList();

      expect(emitted, hasLength(1));
      final data = emitted.single as ResourceData;
      expect(data.source, DataSource.cache);
      expect(_adapter.requests, isEmpty);
    });

    test('un dato vencido se muestra y revalida con If-None-Match', () async {
      await _local.writePage(
        0,
        _pageEntry(fetchedAt: _now.subtract(const Duration(days: 2))),
      );
      final repo = _build(
        (_) => jsonResponse(
          '',
          status: 304,
          headers: {'cache-control': 'public, max-age=600'},
        ),
      );

      final emitted = await repo.watchPage(0).toList();

      expect(emitted, hasLength(2));
      expect((emitted[0] as ResourceData).source, DataSource.cache);
      final network = emitted[1] as ResourceData;
      expect(network.source, DataSource.network);
      expect(network.fetchedAt, _now);
      expect(network.value.items, hasLength(30));
      expect(_adapter.requests.single.headers['If-None-Match'], _etag);
    });

    test('un 304 renueva fetchedAt y max-age de lo guardado', () async {
      await _local.writePage(
        0,
        _pageEntry(fetchedAt: _now.subtract(const Duration(days: 2))),
      );
      final repo = _build(
        (_) => jsonResponse(
          '',
          status: 304,
          headers: {'cache-control': 'public, max-age=600'},
        ),
      );

      await repo.watchPage(0).toList();

      final stored = await _local.readPage(0);
      expect(stored, isNotNull);
      expect(stored!.fetchedAt, _now);
      expect(stored.maxAgeSeconds, 600);
      expect(stored.etag, _etag);
      expect(stored.payload['offset'], 0);
    });

    test('forceRefresh consulta aunque el dato esté vigente', () async {
      await _local.writePage(
        0,
        _pageEntry(fetchedAt: _now.subtract(const Duration(hours: 1))),
      );
      final repo = _build(
        (_) => jsonResponse(fixture('pokemon_page_offset0_limit30.json')),
      );

      final emitted = await repo.watchPage(0, forceRefresh: true).toList();

      expect(emitted, hasLength(2));
      expect((emitted[0] as ResourceData).source, DataSource.cache);
      expect((emitted[1] as ResourceData).source, DataSource.network);
      expect(_adapter.requests, hasLength(1));
    });

    test('sin red, un dato vencido queda como falla con lo guardado', () async {
      await _local.writePage(
        0,
        _pageEntry(fetchedAt: _now.subtract(const Duration(days: 2))),
      );
      final repo = _build(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );

      final emitted = await repo.watchPage(0).toList();

      expect(emitted, hasLength(2));
      final failure = emitted[1] as ResourceFailure;
      expect(failure.failure, const NetworkFailure());
      expect(failure.cached, isNotNull);
    });
    test(
      'página dañada con schema válido: se borra y se consulta sin ETag',
      () async {
        await _local.writePage(0, _corruptEntry());
        final repo = _build(
          (_) => jsonResponse(fixture('pokemon_page_offset0_limit30.json')),
        );

        final emitted = await repo.watchPage(0).toList();

        expect(emitted.single, isA<ResourceData>());
        expect((emitted.single as ResourceData).source, DataSource.network);
        expect(
          _adapter.requests.single.headers.containsKey('If-None-Match'),
          isFalse,
        );
        final stored = await _local.readPage(0);
        expect(stored!.payload, isNot(equals({'bad': 1})));
      },
    );
  });

  group('PokemonRepositoryImpl.watchDetail con caché', () {
    test('un detalle vigente se entrega sin consultar la red', () async {
      await _local.writeDetail(
        25,
        _detailEntry(fetchedAt: _now.subtract(const Duration(hours: 1))),
      );
      final repo = _build((_) => jsonResponse(fixture('pokemon_25.json')));

      final emitted = await repo.watchDetail(25).toList();

      expect(emitted, hasLength(1));
      expect((emitted.single as ResourceData).source, DataSource.cache);
      expect(_adapter.requests, isEmpty);
    });

    test('un 200 nuevo reemplaza lo guardado y se vuelve a guardar', () async {
      await _local.writeDetail(
        25,
        _detailEntry(fetchedAt: _now.subtract(const Duration(days: 2))),
      );
      final repo = _build((_) => jsonResponse(fixture('pokemon_25.json')));

      final emitted = await repo.watchDetail(25).toList();

      expect(emitted, hasLength(2));
      expect((emitted[1] as ResourceData).source, DataSource.network);
      final stored = await _local.readDetail(25);
      expect(stored!.fetchedAt, _now);
    });

    test(
      'detalle dañado con schema válido: se borra y se consulta sin ETag',
      () async {
        await _local.writeDetail(25, _corruptEntry());
        final repo = _build((_) => jsonResponse(fixture('pokemon_25.json')));

        final emitted = await repo.watchDetail(25).toList();

        expect(emitted.single, isA<ResourceData>());
        expect((emitted.single as ResourceData).source, DataSource.network);
        expect(
          _adapter.requests.single.headers.containsKey('If-None-Match'),
          isFalse,
        );
        final stored = await _local.readDetail(25);
        expect(stored!.payload, isNot(equals({'bad': 1})));
      },
    );
  });
}

CacheEntry _corruptEntry() => CacheEntry(
  schemaVersion: cacheSchemaVersion,
  fetchedAt: _now,
  maxAgeSeconds: 86400,
  etag: _etag,
  payload: const {'bad': 1},
);
