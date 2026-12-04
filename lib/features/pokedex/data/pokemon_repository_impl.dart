import 'package:pokedex/core/errors/failures.dart';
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
    throw UnimplementedError('watchDetail llega en T028');
  }

  Future<Resource<PokemonPage>> _sharedPage(int offset) {
    return _pagesInFlight.putIfAbsent(
      offset,
      () => _loadPage(offset).whenComplete(() {
        _pagesInFlight.remove(offset);
      }),
    );
  }

  Future<Resource<PokemonPage>> _loadPage(int offset) async {
    try {
      final remote = await _remote.fetchPage(offset);
      return ResourceData<PokemonPage>(
        value: remote.page,
        source: DataSource.network,
        fetchedAt: _now(),
      );
    } on Failure catch (failure) {
      return ResourceFailure<PokemonPage>(failure: failure);
    } catch (_) {
      return const ResourceFailure<PokemonPage>(failure: UnexpectedFailure());
    }
  }
}
