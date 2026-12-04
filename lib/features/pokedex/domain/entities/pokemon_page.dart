import 'package:equatable/equatable.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokedex_size.dart';

/// Un tramo del catálogo que empieza en [offset].
final class PokemonPage extends Equatable {
  const PokemonPage({required this.offset, required this.items});

  final int offset;
  final List<PokemonSummary> items;

  /// Hay más páginas si todavía no llegamos al último número de la Pokédex.
  bool get hasMore => offset + items.length < pokedexSize;

  @override
  List<Object?> get props => [offset, items];
}
