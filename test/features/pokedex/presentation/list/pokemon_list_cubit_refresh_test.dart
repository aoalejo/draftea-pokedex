import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';

class _MockRepository extends Mock implements PokemonRepository {}

final DateTime _oldFetch = DateTime.utc(2026, 12, 3, 8);
final DateTime _newFetch = DateTime.utc(2026, 12, 4, 12);

PokemonPage _page(String name) => PokemonPage(
  offset: 0,
  items: <PokemonSummary>[
    PokemonSummary(
      id: 1,
      name: name,
      spriteUrl: 'https://example.invalid/1.png',
    ),
  ],
);

ListLoaded _loaded(
  PokemonPage page, {
  required DateTime fetchedAt,
  bool refreshing = false,
}) => ListLoaded(
  items: page.items,
  hasMore: page.hasMore,
  loadMore: LoadMoreStatus.idle,
  oldestFetchedAt: fetchedAt,
  isRefreshing: refreshing,
);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    // Primera carga: lo guardado, vigente o no; el refresco va a la red.
    when(() => repository.watchPage(0)).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.value(
        ResourceData(
          value: _page('vieja'),
          source: DataSource.cache,
          fetchedAt: _oldFetch,
        ),
      ),
    );
  });

  blocTest<PokemonListCubit, PokemonListState>(
    'refresh trae la página 1 con forceRefresh y arma la lista desde ahí',
    setUp: () {
      when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
        (_) => Stream<Resource<PokemonPage>>.value(
          ResourceData(
            value: _page('nueva'),
            source: DataSource.network,
            fetchedAt: _newFetch,
          ),
        ),
      );
    },
    build: () => PokemonListCubit(repository: repository),
    act: (PokemonListCubit cubit) async {
      await cubit.load();
      await cubit.refresh();
    },
    expect: () => <PokemonListState>[
      const ListLoading(),
      _loaded(_page('vieja'), fetchedAt: _oldFetch),
      _loaded(_page('vieja'), fetchedAt: _oldFetch, refreshing: true),
      _loaded(_page('nueva'), fetchedAt: _newFetch, refreshing: true),
      _loaded(_page('nueva'), fetchedAt: _newFetch),
    ],
    verify: (_) {
      verify(() => repository.watchPage(0, forceRefresh: true)).called(1);
    },
  );

  blocTest<PokemonListCubit, PokemonListState>(
    'refresh sin red deja lo mostrado y no pasa a error',
    setUp: () {
      when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
        (_) => Stream<Resource<PokemonPage>>.value(
          ResourceFailure(
            failure: const NetworkFailure(),
            cached: _page('vieja'),
          ),
        ),
      );
    },
    build: () => PokemonListCubit(repository: repository),
    act: (PokemonListCubit cubit) async {
      await cubit.load();
      await cubit.refresh();
    },
    expect: () => <PokemonListState>[
      const ListLoading(),
      _loaded(_page('vieja'), fetchedAt: _oldFetch),
      _loaded(_page('vieja'), fetchedAt: _oldFetch, refreshing: true),
      _loaded(_page('vieja'), fetchedAt: _oldFetch),
    ],
  );

  test('un refresh con otro en curso devuelve el mismo future', () async {
    final Completer<Resource<PokemonPage>> network =
        Completer<Resource<PokemonPage>>();
    when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.fromFuture(network.future),
    );
    final PokemonListCubit cubit = PokemonListCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();

    final Future<bool> first = cubit.refresh();
    final Future<bool> second = cubit.refresh();

    expect(identical(first, second), isTrue);
    network.complete(
      ResourceData(
        value: _page('nueva'),
        source: DataSource.network,
        fetchedAt: _newFetch,
      ),
    );
    expect(await first, isTrue);
    verify(() => repository.watchPage(0, forceRefresh: true)).called(1);
  });

  test('refresh devuelve true si la red respondió y false si no', () async {
    final PokemonListCubit cubit = PokemonListCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();

    when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.value(
        ResourceData(
          value: _page('nueva'),
          source: DataSource.network,
          fetchedAt: _newFetch,
        ),
      ),
    );
    expect(await cubit.refresh(), isTrue);

    when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.value(
        const ResourceFailure(failure: NetworkFailure()),
      ),
    );
    expect(await cubit.refresh(), isFalse);
  });
}
