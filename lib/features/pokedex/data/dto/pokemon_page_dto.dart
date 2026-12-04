import 'package:pokedex/features/pokedex/data/pokemon_id.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

/// Traduce una página del listado entre la PokéAPI, la caché y el dominio.
///
/// Solo conserva lo que muestra la UI: número, nombre y sprite (FR-013).
abstract final class PokemonPageDto {
  /// Arma la página desde el JSON de `GET pokemon?offset&limit`.
  ///
  /// Descarta los resultados cuya URL no da un id válido. Lanza
  /// [FormatException] si `results` falta o un resultado no tiene la forma esperada.
  static PokemonPage fromApi(Map<String, dynamic> json, int offset) {
    final results = json['results'];
    if (results is! List<dynamic>) {
      throw const FormatException('Pokemon page has no results list');
    }

    final items = <PokemonSummary>[];
    for (final result in results) {
      final summary = _summaryFromApi(result);
      if (summary != null) items.add(summary);
    }
    return PokemonPage(offset: offset, items: items);
  }

  /// Payload de la página para la caché (contracts/local-storage.md).
  static Map<String, dynamic> toCacheJson(PokemonPage page) => {
    'offset': page.offset,
    'items': [
      for (final item in page.items) {'id': item.id, 'name': item.name},
    ],
  };

  /// Lee el payload guardado. Lanza [FormatException] si no cumple el formato.
  static PokemonPage fromCacheJson(Map<String, dynamic> json) {
    final offset = json['offset'];
    final items = json['items'];
    if (offset is! int || items is! List<dynamic>) {
      throw const FormatException('Cached page has missing or mistyped fields');
    }

    return PokemonPage(
      offset: offset,
      items: [for (final item in items) _summaryFromCache(item)],
    );
  }

  static PokemonSummary? _summaryFromApi(Object? result) {
    if (result is! Map<String, dynamic>) {
      throw const FormatException('Pokemon result is not an object');
    }

    final name = result['name'];
    final url = result['url'];
    if (name is! String || url is! String) {
      throw const FormatException('Pokemon result has no name or url');
    }

    final id = pokemonIdFromUrl(url);
    if (id == null) return null;
    return PokemonSummary(id: id, name: name, spriteUrl: spriteUrl(id));
  }

  static PokemonSummary _summaryFromCache(Object? item) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('Cached item is not an object');
    }

    final id = item['id'];
    final name = item['name'];
    if (id is! int || name is! String) {
      throw const FormatException('Cached item has missing or mistyped fields');
    }
    return PokemonSummary(id: id, name: name, spriteUrl: spriteUrl(id));
  }
}
