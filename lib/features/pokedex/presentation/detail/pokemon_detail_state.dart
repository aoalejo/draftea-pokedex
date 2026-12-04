import 'package:equatable/equatable.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

/// Estados de la pantalla de detalle. Sellados: cada estado lleva solo lo que le corresponde.
sealed class PokemonDetailState extends Equatable {
  const PokemonDetailState();
}

/// Cargando. [preview] es lo que ya se conoce desde el listado, si se llegó desde ahí.
final class DetailLoading extends PokemonDetailState {
  const DetailLoading({this.preview});

  final PokemonSummary? preview;

  @override
  List<Object?> get props => [preview];
}

/// Con datos. [fetchedAt] es la última descarga correcta.
final class DetailLoaded extends PokemonDetailState {
  const DetailLoaded({
    required this.detail,
    required this.fetchedAt,
    this.isRefreshing = false,
  });

  final PokemonDetail detail;
  final DateTime fetchedAt;
  final bool isRefreshing;

  @override
  List<Object?> get props => [detail, fetchedAt, isRefreshing];
}

/// El id no existe en la API.
final class DetailNotFound extends PokemonDetailState {
  const DetailNotFound();

  @override
  List<Object?> get props => const [];
}

/// Falla sin datos para mostrar. [preview] se conserva para seguir mostrando algo del listado.
final class DetailError extends PokemonDetailState {
  const DetailError({required this.failure, this.preview});

  final Failure failure;
  final PokemonSummary? preview;

  @override
  List<Object?> get props => [failure, preview];
}
