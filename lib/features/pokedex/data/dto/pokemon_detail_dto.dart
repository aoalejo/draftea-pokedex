import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

/// Traduce el detalle entre la PokéAPI, la caché y el dominio.
///
/// Solo conserva lo que muestra la pantalla de detalle; el resto del JSON
/// (por ejemplo `moves`) se descarta (FR-013).
abstract final class PokemonDetailDto {
  /// Arma el detalle desde el JSON de `GET pokemon/{id}`.
  ///
  /// Lanza [FormatException] si falta un campo requerido, si un campo no
  /// tiene el tipo esperado o si no están las 6 estadísticas base.
  static PokemonDetail fromApi(Map<String, dynamic> json) {
    final id = _int(json, 'id');
    return PokemonDetail(
      id: id,
      name: _string(json, 'name'),
      types: [
        for (final entry in _bySlot(json, 'types'))
          PokemonType.fromSlug(_string(_map(entry['type'], 'type'), 'name')),
      ],
      heightDecimeters: _int(json, 'height'),
      weightHectograms: _int(json, 'weight'),
      stats: _orderedStats([
        for (final entry in _maps(json, 'stats'))
          (
            _string(_map(entry['stat'], 'stat'), 'name'),
            _int(entry, 'base_stat'),
          ),
      ]),
      abilities: [
        for (final entry in _bySlot(json, 'abilities'))
          Ability(
            name: _string(_map(entry['ability'], 'ability'), 'name'),
            isHidden: _bool(entry, 'is_hidden'),
          ),
      ],
      artworkUrl: artworkUrl(id),
    );
  }

  /// Payload del detalle para la caché (contracts/local-storage.md).
  ///
  /// El `slot` se reconstruye a partir del orden de la lista, que es el que
  /// importa para la UI.
  static Map<String, dynamic> toCacheJson(PokemonDetail detail) => {
    'id': detail.id,
    'name': detail.name,
    'height': detail.heightDecimeters,
    'weight': detail.weightHectograms,
    'types': [
      for (final (index, type) in detail.types.indexed)
        {'slot': index + 1, 'name': type.slug},
    ],
    'stats': [
      for (final stat in detail.stats)
        {'name': stat.kind.slug, 'value': stat.value},
    ],
    'abilities': [
      for (final (index, ability) in detail.abilities.indexed)
        {'slot': index + 1, 'name': ability.name, 'hidden': ability.isHidden},
    ],
  };

  /// Lee el payload guardado. Lanza [FormatException] si no cumple el formato.
  static PokemonDetail fromCacheJson(Map<String, dynamic> json) {
    final id = _int(json, 'id');
    return PokemonDetail(
      id: id,
      name: _string(json, 'name'),
      types: [
        for (final entry in _bySlot(json, 'types'))
          PokemonType.fromSlug(_string(entry, 'name')),
      ],
      heightDecimeters: _int(json, 'height'),
      weightHectograms: _int(json, 'weight'),
      stats: _orderedStats([
        for (final entry in _maps(json, 'stats'))
          (_string(entry, 'name'), _int(entry, 'value')),
      ]),
      abilities: [
        for (final entry in _bySlot(json, 'abilities'))
          Ability(
            name: _string(entry, 'name'),
            isHidden: _bool(entry, 'hidden'),
          ),
      ],
      artworkUrl: artworkUrl(id),
    );
  }

  /// Ordena las estadísticas en el orden de [StatKind]. Ignora las que no
  /// conoce y exige exactamente una de cada una de las 6.
  static List<BaseStat> _orderedStats(Iterable<(String, int)> raw) {
    final values = <StatKind, int>{};
    for (final (slug, value) in raw) {
      final kind = _statKindFromSlug(slug);
      if (kind == null) continue;
      if (values.containsKey(kind)) {
        throw FormatException('Pokemon detail repeats the stat "$slug"');
      }
      values[kind] = value;
    }

    if (values.length != StatKind.values.length) {
      throw const FormatException('Pokemon detail must have the 6 base stats');
    }
    return [
      for (final kind in StatKind.values)
        BaseStat(kind: kind, value: values[kind]!),
    ];
  }

  static StatKind? _statKindFromSlug(String slug) {
    for (final kind in StatKind.values) {
      if (kind.slug == slug) return kind;
    }
    return null;
  }

  /// Devuelve la lista [key] de [json] ordenada por `slot`.
  static List<Map<String, dynamic>> _bySlot(
    Map<String, dynamic> json,
    String key,
  ) {
    final entries = _maps(json, key)
      ..sort((a, b) => _int(a, 'slot').compareTo(_int(b, 'slot')));
    return entries;
  }

  static List<Map<String, dynamic>> _maps(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List<dynamic>) {
      throw FormatException('Pokemon detail "$key" is not a list');
    }
    return [for (final entry in value) _map(entry, key)];
  }

  static Map<String, dynamic> _map(Object? value, String key) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('Pokemon detail "$key" is not an object');
    }
    return value;
  }

  static int _int(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! int) {
      throw FormatException('Pokemon detail has missing or mistyped "$key"');
    }
    return value;
  }

  static String _string(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String) {
      throw FormatException('Pokemon detail has missing or mistyped "$key"');
    }
    return value;
  }

  static bool _bool(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! bool) {
      throw FormatException('Pokemon detail has missing or mistyped "$key"');
    }
    return value;
  }
}
