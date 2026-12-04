import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/features/pokedex/data/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

import '../../../helpers/fake_http_adapter.dart';
import '../../../helpers/fixture.dart';

final _now = DateTime.utc(2026, 12, 4, 12);

const _page0 = 'pokemon_page_offset0_limit30.json';

typedef _Built = ({PokemonRepositoryImpl repo, FakeHttpAdapter adapter});

/// Repositorio real sobre una fuente remota con [FakeHttpAdapter]: sin red.
_Built _build(ResponseBody Function(RequestOptions) handler) {
  final adapter = FakeHttpAdapter(handler);
  final dio = createDio()..httpClientAdapter = adapter;
  final repo = PokemonRepositoryImpl(
    remote: PokeApiRemoteDataSource(dio),
    now: () => _now,
  );
  return (repo: repo, adapter: adapter);
}

void main() {
  group('PokemonRepositoryImpl.watchPage', () {
    test('emite la página de red con su fecha y cierra', () async {
      final (:repo, :adapter) = _build((_) => jsonResponse(fixture(_page0)));

      final emitted = await repo.watchPage(0).toList();

      expect(emitted, hasLength(1));
      final data = emitted.single as ResourceData;
      expect(data.source, DataSource.network);
      expect(data.fetchedAt, _now);
      expect(data.value.items, hasLength(30));
      expect(adapter.requests, hasLength(1));
    });

    test('emite ResourceFailure de red cuando no hay conexión', () async {
      final (:repo, adapter: _) = _build(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );

      final emitted = await repo.watchPage(0).toList();

      expect(emitted, hasLength(1));
      final failure = emitted.single as ResourceFailure;
      expect(failure.failure, const NetworkFailure());
      expect(failure.cached, isNull);
    });

    test('emite UnexpectedFailure ante un 500', () async {
      final (:repo, adapter: _) = _build(
        (_) => jsonResponse('{}', status: 500),
      );

      final emitted = await repo.watchPage(0).toList();

      final failure = emitted.single as ResourceFailure;
      expect(failure.failure, const UnexpectedFailure());
    });

    test(
      'dos llamadas simultáneas al mismo offset hacen un solo pedido',
      () async {
        final (:repo, :adapter) = _build((_) => jsonResponse(fixture(_page0)));

        final results = await Future.wait([
          repo.watchPage(0).toList(),
          repo.watchPage(0).toList(),
        ]);

        expect(adapter.requests, hasLength(1));
        expect(results[0].single, results[1].single);
      },
    );

    test('un pedido nuevo después de terminar sí sale a la red', () async {
      final (:repo, :adapter) = _build((_) => jsonResponse(fixture(_page0)));

      await repo.watchPage(0).toList();
      await repo.watchPage(0).toList();

      expect(adapter.requests, hasLength(2));
    });

    test('offsets distintos no comparten pedido', () async {
      final (:repo, :adapter) = _build((_) => jsonResponse(fixture(_page0)));

      await Future.wait([
        repo.watchPage(0).toList(),
        repo.watchPage(30).toList(),
      ]);

      expect(adapter.requests, hasLength(2));
    });
  });

  group('PokemonRepositoryImpl.watchDetail', () {
    test('lanza UnimplementedError hasta T028', () {
      final (:repo, adapter: _) = _build((_) => jsonResponse('{}'));

      expect(() => repo.watchDetail(25), throwsUnimplementedError);
    });
  });
}
