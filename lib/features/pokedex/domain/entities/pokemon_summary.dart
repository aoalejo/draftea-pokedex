import 'package:equatable/equatable.dart';

/// Último número de la Pokédex nacional, sin variaciones.
const int pokedexSize = 1025;

/// Un ítem del listado: número de Pokédex, nombre (slug de la API) y sprite chico.
final class PokemonSummary extends Equatable {
  const PokemonSummary({
    required this.id,
    required this.name,
    required this.spriteUrl,
  });

  final int id;
  final String name;

  /// URL del sprite de 96 px. La arma la capa data a partir del id.
  final String spriteUrl;

  @override
  List<Object?> get props => [id, name, spriteUrl];
}
