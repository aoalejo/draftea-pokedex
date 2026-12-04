import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';

/// Traduce los eventos del repositorio a estados de la pantalla de detalle (D22, D23, D36).
///
/// No sabe nada de vigencia de caché: el repositorio decide qué emitir.
class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  PokemonDetailCubit({
    required this.id,
    required PokemonRepository repository,
    PokemonSummary? preview,
  }) : _repository = repository,
       _preview = preview,
       super(DetailLoading(preview: preview));

  final int id;
  final PokemonRepository _repository;
  final PokemonSummary? _preview;
  StreamSubscription<Resource<PokemonDetail>>? _subscription;

  /// Escucha el repositorio. El future termina cuando el stream se cierra.
  Future<void> load() async {
    await _subscription?.cancel();
    final done = Completer<void>();
    _subscription = _repository
        .watchDetail(id)
        .listen(
          _onResource,
          onError: (Object error, StackTrace stackTrace) =>
              _onFailure(const UnexpectedFailure()),
          onDone: done.complete,
        );
    return done.future;
  }

  /// Vuelve a mostrar el estado de carga con la vista previa y consulta de nuevo.
  Future<void> retry() {
    emit(DetailLoading(preview: _preview));
    return load();
  }

  void _onResource(Resource<PokemonDetail> resource) {
    switch (resource) {
      case ResourceData<PokemonDetail>(:final value, :final fetchedAt):
        emit(DetailLoaded(detail: value, fetchedAt: fetchedAt));
      case ResourceFailure<PokemonDetail>(:final failure):
        _onFailure(failure);
    }
  }

  void _onFailure(Failure failure) {
    if (failure is NotFoundFailure) {
      emit(const DetailNotFound());
      return;
    }
    // D36: si ya hay datos en pantalla, la falla se queda con lo que se muestra.
    if (state is DetailLoaded) return;
    emit(DetailError(failure: failure, preview: _preview));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
