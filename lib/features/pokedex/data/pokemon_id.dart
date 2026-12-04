import 'package:pokedex/features/pokedex/domain/pokedex_size.dart';

final RegExp _pokemonUrlPattern = RegExp(
  r'^https://pokeapi\.co/api/v2/pokemon/(\d+)/$',
);

/// Saca el id de la URL de un resultado del listado.
///
/// Devuelve `null` si la URL no tiene el formato esperado o si el id queda
/// fuera de 1..[pokedexSize]. Quien lo llama descarta ese ítem.
int? pokemonIdFromUrl(String url) {
  final match = _pokemonUrlPattern.firstMatch(url);
  if (match == null) return null;

  final id = int.tryParse(match.group(1)!);
  if (id == null || id < 1 || id > pokedexSize) return null;
  return id;
}
