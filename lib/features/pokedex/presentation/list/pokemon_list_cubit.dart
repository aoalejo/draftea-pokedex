import 'dart:async';
import 'dart:collection';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';

/// A cuántos ítems del final se pide la página siguiente (FR-003).
const int _prefetchDistance = 10;

/// Un pedido en curso. Su future se completa al terminar, fallar o cancelarse.
final class _Request {
  final Completer<void> completer = Completer<void>();
  StreamSubscription<Resource<PokemonPage>>? subscription;
}

/// Estado del listado (D22, D23, D36). Depende solo de [PokemonRepository].
final class PokemonListCubit extends Cubit<PokemonListState> {
  PokemonListCubit({required PokemonRepository repository})
    : _repository = repository,
      super(const ListLoading());

  final PokemonRepository _repository;

  /// Páginas recibidas por offset. Un dato nuevo del mismo offset reemplaza al anterior.
  final SplayTreeMap<int, ResourceData<PokemonPage>> _pages = SplayTreeMap();

  /// Pedidos en curso por offset, para no repetir ninguno.
  final Map<int, _Request> _requests = {};

  LoadMoreStatus _loadMore = LoadMoreStatus.idle;
  Failure? _loadMoreFailure;
  bool _refreshing = false;
  bool _refreshedFromNetwork = false;

  /// Refresco en curso: un `refresh()` que llega antes de que termine devuelve este mismo future.
  Future<bool>? _inFlightRefresh;

  /// Su future se completa cuando el pedido termina, falla o se cancela.
  Future<void> load() {
    _cancelRequests();
    _pages.clear();
    _loadMore = LoadMoreStatus.idle;
    _loadMoreFailure = null;
    emit(const ListLoading());
    return _request(0);
  }

  Future<void> retry() => load();

  /// Trae de nuevo la primera página aunque esté vigente (FR-030). Cuando llega
  /// de la red, la lista se arma desde esa página. Sin red, lo mostrado queda.
  /// Devuelve true si la red respondió: la pantalla lo usa para `acknowledge()`.
  Future<bool> refresh() => _inFlightRefresh ??= _runRefresh().whenComplete(
    () => _inFlightRefresh = null,
  );

  Future<bool> _runRefresh() async {
    _cancelRequests();
    _loadMore = LoadMoreStatus.idle;
    _loadMoreFailure = null;
    _refreshing = true;
    _refreshedFromNetwork = false;
    _publish();
    await _request(0, forceRefresh: true);
    if (isClosed) return false;
    _refreshing = false;
    _publish();
    return _refreshedFromNetwork;
  }

  void onItemVisible(int index) {
    if (_refreshing) return;
    final current = state;
    if (current is! ListLoaded || !current.hasMore) return;
    if (_loadMore != LoadMoreStatus.idle) return;
    if (index < current.items.length - _prefetchDistance) return;
    unawaited(_loadNext());
  }

  Future<void> retryLoadMore() {
    if (_refreshing || _loadMore != LoadMoreStatus.failed) {
      return Future.value();
    }
    return _loadNext();
  }

  Future<void> _loadNext() {
    final last = _pages.values.last.value;
    final offset = last.offset + last.items.length;
    final inFlight = _requests[offset];
    if (inFlight != null) return inFlight.completer.future;

    _loadMore = LoadMoreStatus.loading;
    _loadMoreFailure = null;
    _publish();
    return _request(offset);
  }

  Future<void> _request(int offset, {bool forceRefresh = false}) {
    final existing = _requests[offset];
    if (existing != null) return existing.completer.future;

    final request = _Request();
    _requests[offset] = request;
    var receivedData = false;
    request.subscription = _repository
        .watchPage(offset, forceRefresh: forceRefresh)
        .listen(
          (resource) {
            switch (resource) {
              case ResourceData<PokemonPage>(:final source):
                receivedData = true;
                if (_refreshing && offset == 0) {
                  if (source == DataSource.network) {
                    _refreshedFromNetwork = true;
                    // La página 1 nueva arma la lista: se descartan las siguientes.
                    // Nada pedido antes del rearmado puede sobrevivir a él.
                    _pages.removeWhere((int key, _) => key > 0);
                    _cancelRequests(except: 0);
                  }
                }
                _pages[offset] = resource;
                if (offset > 0) {
                  _loadMore = LoadMoreStatus.idle;
                  _loadMoreFailure = null;
                }
                _publish();
              case ResourceFailure<PokemonPage>(:final failure):
                // La falla cierra el pedido antes de emitir, para que un
                // reintento inmediato no quede bloqueado por el pedido viejo.
                _finish(offset, request);
                // D36: si ya llegó un dato de este pedido, se conserva lo mostrado
                // y el `cached` repetido se ignora.
                if (!receivedData) _onFailure(offset, failure);
            }
          },
          onError: (Object _) {
            _finish(offset, request);
            if (!receivedData) _onFailure(offset, const UnexpectedFailure());
          },
          onDone: () {
            // Si una falla ya cerró el pedido, el cierre del stream no cambia nada.
            final stillPending = identical(_requests[offset], request);
            _finish(offset, request);
            if (stillPending && !receivedData) _onEmptyStream(offset);
          },
        );
    return request.completer.future;
  }

  void _finish(int offset, _Request request) {
    if (identical(_requests[offset], request)) _requests.remove(offset);
    if (!request.completer.isCompleted) request.completer.complete();
  }

  /// El stream se cerró sin dato ni falla: sin esto, la UI quedaría cargando para siempre.
  void _onEmptyStream(int offset) {
    if (offset == 0) {
      if (_pages.isEmpty) emit(const ListError(UnexpectedFailure()));
      return;
    }
    _loadMore = LoadMoreStatus.idle;
    _loadMoreFailure = null;
    _publish();
  }

  void _onFailure(int offset, Failure failure) {
    if (offset == 0) {
      if (_pages.isEmpty) emit(ListError(failure));
      return;
    }
    _loadMore = LoadMoreStatus.failed;
    _loadMoreFailure = failure;
    _publish();
  }

  void _publish() {
    if (_pages.isEmpty) return;

    final items = [for (final page in _pages.values) ...page.value.items];
    if (items.isEmpty) {
      emit(const ListEmpty());
      return;
    }

    emit(
      ListLoaded(
        items: List.unmodifiable(items),
        hasMore: _pages.values.last.value.hasMore,
        loadMore: _loadMore,
        loadMoreFailure: _loadMoreFailure,
        oldestFetchedAt: _pages.values
            .map((page) => page.fetchedAt)
            .reduce((a, b) => a.isBefore(b) ? a : b),
        isRefreshing: _refreshing,
      ),
    );
  }

  /// Cancela los pedidos en curso (salvo el del offset [except]) y completa sus futures,
  /// para que nadie quede esperando.
  void _cancelRequests({int? except}) {
    final offsets = [
      for (final offset in _requests.keys)
        if (offset != except) offset,
    ];
    for (final offset in offsets) {
      final request = _requests.remove(offset)!;
      request.subscription?.cancel();
      if (!request.completer.isCompleted) request.completer.complete();
    }
  }

  @override
  Future<void> close() {
    _cancelRequests();
    return super.close();
  }
}
