import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';

/// Contrato del repositorio de Pokémon. Los Cubits dependen solo de esta interfaz.
abstract interface class PokemonRepository {
  /// Emite según la política de caché y se cierra.
  Stream<Resource<PokemonPage>> watchPage(
    int offset, {
    bool forceRefresh = false,
  });

  /// Emite según la política de caché y se cierra.
  Stream<Resource<PokemonDetail>> watchDetail(
    int id, {
    bool forceRefresh = false,
  });
}
