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
  Completer<void>? _pending;
  bool _refreshing = false;
  bool _refreshedFromNetwork = false;

  /// Refresco en curso: un `refresh()` que llega antes de que termine devuelve este mismo future.
  Future<bool>? _inFlightRefresh;

  /// Escucha el repositorio. El future se completa cuando el stream termina,
  /// da error o la suscripción se cancela (por [retry] o [close]).
  Future<void> load() => _listen();

  /// Consulta de nuevo aunque los datos estén vigentes (FR-030). Con datos en
  /// pantalla se queda lo mostrado; sin red no hay error. Devuelve true si la
  /// red respondió: la pantalla lo usa para `acknowledge()` (FR-031).
  Future<bool> refresh() => _inFlightRefresh ??= _runRefresh().whenComplete(
    () => _inFlightRefresh = null,
  );

  Future<bool> _runRefresh() async {
    _refreshing = true;
    _refreshedFromNetwork = false;
    final PokemonDetailState current = state;
    emit(
      current is DetailLoaded
          ? DetailLoaded(
              detail: current.detail,
              fetchedAt: current.fetchedAt,
              isRefreshing: true,
            )
          : DetailLoading(preview: _preview),
    );
    await _listen(forceRefresh: true);
    if (isClosed) return false;
    _refreshing = false;
    final PokemonDetailState after = state;
    if (after is DetailLoaded && after.isRefreshing) {
      emit(DetailLoaded(detail: after.detail, fetchedAt: after.fetchedAt));
    }
    return _refreshedFromNetwork;
  }

  Future<void> _listen({bool forceRefresh = false}) async {
    await _cancelSubscription();
    final done = Completer<void>();
    _pending = done;
    _subscription = _repository
        .watchDetail(id, forceRefresh: forceRefresh)
        .listen(
          _onResource,
          onError: (Object error, StackTrace stackTrace) {
            _onFailure(const UnexpectedFailure());
            _completePending();
          },
          onDone: _completePending,
        );
    return done.future;
  }

  Future<void> _cancelSubscription() async {
    _completePending();
    final StreamSubscription<Resource<PokemonDetail>>? subscription =
        _subscription;
    _subscription = null;
    // Sin esperar: al cancelar, el stream deja de entregar eventos.
    unawaited(subscription?.cancel());
  }

  void _completePending() {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete();
  }

  /// Vuelve a mostrar el estado de carga con la vista previa y consulta de nuevo.
  Future<void> retry() {
    emit(DetailLoading(preview: _preview));
    return load();
  }

  void _onResource(Resource<PokemonDetail> resource) {
    switch (resource) {
      case ResourceData<PokemonDetail>(
        :final value,
        :final fetchedAt,
        :final source,
      ):
        if (_refreshing && source == DataSource.network) {
          _refreshedFromNetwork = true;
        }
        emit(
          DetailLoaded(
            detail: value,
            fetchedAt: fetchedAt,
            isRefreshing: _refreshing,
          ),
        );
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
    await _cancelSubscription();
    return super.close();
  }
}
