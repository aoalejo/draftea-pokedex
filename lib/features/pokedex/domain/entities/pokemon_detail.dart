import 'package:equatable/equatable.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

/// Estadísticas base, en el orden en que la UI las muestra.
enum StatKind {
  hp('hp'),
  attack('attack'),
  defense('defense'),
  specialAttack('special-attack'),
  specialDefense('special-defense'),
  speed('speed');

  const StatKind(this.slug);

  /// Nombre de la estadística tal como lo entrega la API.
  final String slug;
}

/// Una estadística base con su valor (de 1 a 255).
final class BaseStat extends Equatable {
  const BaseStat({required this.kind, required this.value});

  final StatKind kind;
  final int value;

  @override
  List<Object?> get props => [kind, value];
}

/// Una habilidad del Pokémon. [isHidden] indica si es la habilidad oculta.
final class Ability extends Equatable {
  const Ability({required this.name, required this.isHidden});

  final String name;
  final bool isHidden;

  @override
  List<Object?> get props => [name, isHidden];
}

/// El detalle de un Pokémon, con los datos que muestra la pantalla de detalle.
final class PokemonDetail extends Equatable {
  const PokemonDetail({
    required this.id,
    required this.name,
    required this.types,
    required this.heightDecimeters,
    required this.weightHectograms,
    required this.stats,
    required this.abilities,
    required this.artworkUrl,
  });

  final int id;
  final String name;
  final List<PokemonType> types;

  /// URL del artwork oficial. La arma la capa data a partir del id.
  final String artworkUrl;

  /// Altura en decímetros, como la entrega la API.
  final int heightDecimeters;

  /// Peso en hectogramos, como la entrega la API.
  final int weightHectograms;

  final List<BaseStat> stats;
  final List<Ability> abilities;

  double get heightMeters => heightDecimeters / 10;

  double get weightKilograms => weightHectograms / 10;

  @override
  List<Object?> get props => [
    id,
    name,
    types,
    heightDecimeters,
    weightHectograms,
    stats,
    abilities,
    artworkUrl,
  ];
}
