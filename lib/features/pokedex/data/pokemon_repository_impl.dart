import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/cached_resource_loader.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

/// Repositorio de Pokémon solo online (T018). La caché se conecta en T037.
final class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl({
    required PokeApiRemoteDataSource remote,
    required DateTime Function() now,
  }) : _remote = remote,
       _now = now;

  final PokeApiRemoteDataSource _remote;
  final DateTime Function() _now;

  /// Pedidos en curso por offset: una llamada repetida reutiliza el mismo future (FR-005).
  final Map<int, Future<Resource<PokemonPage>>> _pagesInFlight = {};

  /// Pedidos en curso por id de detalle, con la misma deduplicación que las páginas.
  final Map<int, Future<Resource<PokemonDetail>>> _detailsInFlight = {};

  @override
  Stream<Resource<PokemonPage>> watchPage(
    int offset, {
    bool forceRefresh = false,
  }) {
    return Stream.fromFuture(_sharedPage(offset));
  }

  @override
  Stream<Resource<PokemonDetail>> watchDetail(
    int id, {
    bool forceRefresh = false,
  }) {
    return Stream.fromFuture(_sharedDetail(id));
  }

  Future<Resource<PokemonPage>> _sharedPage(int offset) {
    return _deduplicated(_pagesInFlight, offset, () => _loadPage(offset));
  }

  Future<Resource<PokemonDetail>> _sharedDetail(int id) {
    return _deduplicated(_detailsInFlight, id, () => _loadDetail(id));
  }

  /// Reutiliza el pedido en curso para [key]. Al terminar, bien o mal, lo quita del mapa.
  Future<Resource<T>> _deduplicated<K, T>(
    Map<K, Future<Resource<T>>> inFlight,
    K key,
    Future<Resource<T>> Function() load,
  ) {
    return inFlight.putIfAbsent(
      key,
      () => load().whenComplete(() {
        // Bloque sin valor: un callback que devuelva el future lo espera a sí mismo.
        inFlight.remove(key);
      }),
    );
  }

  Future<Resource<PokemonPage>> _loadPage(int offset) async {
    try {
      final remote = await _remote.fetchPage(offset);
      // Sin ETag no sale If-None-Match, así que no hay 304 aquí (T037 lo conecta).
      final page = switch (remote) {
        RemoteFresh<PokemonPage>(:final value) => value,
        RemoteNotModified<PokemonPage>() => throw const UnexpectedFailure(),
      };
      return ResourceData<PokemonPage>(
        value: page,
        source: DataSource.network,
        fetchedAt: _now(),
      );
    } on Failure catch (failure) {
      return ResourceFailure<PokemonPage>(failure: failure);
    } catch (_) {
      return const ResourceFailure<PokemonPage>(failure: UnexpectedFailure());
    }
  }

  Future<Resource<PokemonDetail>> _loadDetail(int id) async {
    try {
      final remote = await _remote.fetchDetail(id);
      final detail = switch (remote) {
        RemoteFresh<PokemonDetail>(:final value) => value,
        RemoteNotModified<PokemonDetail>() => throw const UnexpectedFailure(),
      };
      return ResourceData<PokemonDetail>(
        value: detail,
        source: DataSource.network,
        fetchedAt: _now(),
      );
    } on Failure catch (failure) {
      return ResourceFailure<PokemonDetail>(failure: failure);
    } catch (_) {
      return const ResourceFailure<PokemonDetail>(failure: UnexpectedFailure());
    }
  }
}
