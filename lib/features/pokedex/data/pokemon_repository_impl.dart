import 'package:flutter/foundation.dart';
import 'package:pokedex/features/pokedex/data/cached_resource_loader.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
import 'package:pokedex/features/pokedex/data/local/pokemon_local_data_source.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

/// Repositorio de Pokémon con caché cache-then-network (D2, D12; T037).
///
/// Cada tipo de recurso tiene su [CachedResourceLoader], con claves
/// `offset:{n}` e `id:{n}` (contracts/local-storage.md). Sin [local] (o si las
/// cajas no abrieron, D35) la caché queda deshabilitada y todo sale de la red.
final class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl({
    required PokeApiRemoteDataSource remote,
    required DateTime Function() now,
    PokemonLocalDataSource? local,
    bool isWeb = kIsWeb,
  }) : _remote = remote,
       _local = local ?? PokemonLocalDataSource.disabled() {
    _pages = CachedResourceLoader<PokemonPage>(
      readEntry: (key) => _local.readPage(_numberOf(key)),
      writeEntry: (key, entry) => _local.writePage(_numberOf(key), entry),
      deleteEntry: (key) => _local.deletePage(_numberOf(key)),
      fetchRemote: (key, etag, {required forceRefresh}) => _remote.fetchPage(
        _numberOf(key),
        etag: etag,
        forceRefresh: forceRefresh,
      ),
      fromJson: PokemonPageDto.fromCacheJson,
      toJson: PokemonPageDto.toCacheJson,
      now: now,
      isWeb: isWeb,
    );
    _details = CachedResourceLoader<PokemonDetail>(
      readEntry: (key) => _local.readDetail(_numberOf(key)),
      writeEntry: (key, entry) => _local.writeDetail(_numberOf(key), entry),
      deleteEntry: (key) => _local.deleteDetail(_numberOf(key)),
      fetchRemote: (key, etag, {required forceRefresh}) => _remote.fetchDetail(
        _numberOf(key),
        etag: etag,
        forceRefresh: forceRefresh,
      ),
      fromJson: PokemonDetailDto.fromCacheJson,
      toJson: PokemonDetailDto.toCacheJson,
      now: now,
      isWeb: isWeb,
    );
  }

  final PokeApiRemoteDataSource _remote;
  final PokemonLocalDataSource _local;

  late final CachedResourceLoader<PokemonPage> _pages;
  late final CachedResourceLoader<PokemonDetail> _details;

  @override
  Stream<Resource<PokemonPage>> watchPage(
    int offset, {
    bool forceRefresh = false,
  }) {
    return _pages.watch('offset:$offset', forceRefresh: forceRefresh);
  }

  @override
  Stream<Resource<PokemonDetail>> watchDetail(
    int id, {
    bool forceRefresh = false,
  }) {
    return _details.watch('id:$id', forceRefresh: forceRefresh);
  }

  /// Extrae el número de una clave `offset:{n}` o `id:{n}`. Las claves las arma este archivo.
  static int _numberOf(String key) {
    return int.parse(key.substring(key.indexOf(':') + 1));
  }
}
