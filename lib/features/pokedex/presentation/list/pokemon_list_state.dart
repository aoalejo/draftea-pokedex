import 'package:equatable/equatable.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

/// Estado de "cargar más" dentro de [ListLoaded] (D23).
enum LoadMoreStatus { idle, loading, failed }

/// Estados del listado (D23). Son sellados e inmutables.
sealed class PokemonListState extends Equatable {
  const PokemonListState();
}

final class ListLoading extends PokemonListState {
  const ListLoading();

  @override
  List<Object?> get props => const [];
}

/// Hay ítems para mostrar. [loadMoreFailure] existe solo si [loadMore] es `failed`.
final class ListLoaded extends PokemonListState {
  const ListLoaded({
    required this.items,
    required this.hasMore,
    required this.loadMore,
    required this.oldestFetchedAt,
    this.loadMoreFailure,
    this.isRefreshing = false,
  }) : assert(
         (loadMore == LoadMoreStatus.failed) == (loadMoreFailure != null),
         'loadMoreFailure solo se informa cuando loadMore es failed',
       );

  final List<PokemonSummary> items;
  final bool hasMore;
  final LoadMoreStatus loadMore;
  final Failure? loadMoreFailure;

  /// Mínimo `fetchedAt` de las páginas cargadas: lo más viejo que se muestra.
  final DateTime oldestFetchedAt;
  final bool isRefreshing;

  @override
  List<Object?> get props => [
    items,
    hasMore,
    loadMore,
    loadMoreFailure,
    oldestFetchedAt,
    isRefreshing,
  ];
}

final class ListEmpty extends PokemonListState {
  const ListEmpty();

  @override
  List<Object?> get props => const [];
}

final class ListError extends PokemonListState {
  const ListError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
