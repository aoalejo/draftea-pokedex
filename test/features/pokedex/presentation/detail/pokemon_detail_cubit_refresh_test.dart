import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';

class _MockRepository extends Mock implements PokemonRepository {}

const PokemonDetail _pikachu = PokemonDetail(
  id: 25,
  name: 'pikachu',
  types: <PokemonType>[PokemonType.electric],
  heightDecimeters: 4,
  weightHectograms: 60,
  stats: <BaseStat>[],
  abilities: <Ability>[],
  artworkUrl: 'https://example.invalid/25.png',
);

final DateTime _oldFetch = DateTime.utc(2026, 12, 3, 8);
final DateTime _newFetch = DateTime.utc(2026, 12, 4, 12);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    when(() => repository.watchDetail(25)).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.value(
        ResourceData(
          value: _pikachu,
          source: DataSource.cache,
          fetchedAt: _oldFetch,
        ),
      ),
    );
  });

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'refresh consulta la red con forceRefresh y deja el dato nuevo',
    setUp: () {
      when(() => repository.watchDetail(25, forceRefresh: true)).thenAnswer(
        (_) => Stream<Resource<PokemonDetail>>.value(
          ResourceData(
            value: _pikachu,
            source: DataSource.network,
            fetchedAt: _newFetch,
          ),
        ),
      );
    },
    build: () => PokemonDetailCubit(id: 25, repository: repository),
    act: (PokemonDetailCubit cubit) async {
      await cubit.load();
      await cubit.refresh();
    },
    expect: () => <PokemonDetailState>[
      DetailLoaded(detail: _pikachu, fetchedAt: _oldFetch),
      DetailLoaded(detail: _pikachu, fetchedAt: _oldFetch, isRefreshing: true),
      DetailLoaded(detail: _pikachu, fetchedAt: _newFetch, isRefreshing: true),
      DetailLoaded(detail: _pikachu, fetchedAt: _newFetch),
    ],
    verify: (_) {
      verify(() => repository.watchDetail(25, forceRefresh: true)).called(1);
    },
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'refresh sin red deja los datos y no muestra error',
    setUp: () {
      when(() => repository.watchDetail(25, forceRefresh: true)).thenAnswer(
        (_) => Stream<Resource<PokemonDetail>>.value(
          const ResourceFailure(failure: NetworkFailure(), cached: _pikachu),
        ),
      );
    },
    build: () => PokemonDetailCubit(id: 25, repository: repository),
    act: (PokemonDetailCubit cubit) async {
      await cubit.load();
      await cubit.refresh();
    },
    expect: () => <PokemonDetailState>[
      DetailLoaded(detail: _pikachu, fetchedAt: _oldFetch),
      DetailLoaded(detail: _pikachu, fetchedAt: _oldFetch, isRefreshing: true),
      DetailLoaded(detail: _pikachu, fetchedAt: _oldFetch),
    ],
  );

  test('un refresh con otro en curso devuelve el mismo future', () async {
    final Completer<Resource<PokemonDetail>> network =
        Completer<Resource<PokemonDetail>>();
    when(() => repository.watchDetail(25, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.fromFuture(network.future),
    );
    final PokemonDetailCubit cubit = PokemonDetailCubit(
      id: 25,
      repository: repository,
    );
    addTearDown(cubit.close);
    await cubit.load();

    final Future<bool> first = cubit.refresh();
    final Future<bool> second = cubit.refresh();

    expect(identical(first, second), isTrue);
    network.complete(
      ResourceData(
        value: _pikachu,
        source: DataSource.network,
        fetchedAt: _newFetch,
      ),
    );
    expect(await first, isTrue);
    verify(() => repository.watchDetail(25, forceRefresh: true)).called(1);
  });

  test('refresh devuelve true solo si la red respondió', () async {
    final PokemonDetailCubit cubit = PokemonDetailCubit(
      id: 25,
      repository: repository,
    );
    addTearDown(cubit.close);
    await cubit.load();

    when(() => repository.watchDetail(25, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.value(
        const ResourceFailure(failure: NetworkFailure()),
      ),
    );
    expect(await cubit.refresh(), isFalse);
  });
}
