import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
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

const PokemonSummary _preview = PokemonSummary(
  id: 25,
  name: 'pikachu',
  spriteUrl: 'https://example.invalid/25-sprite.png',
);

final DateTime _cachedAt = DateTime.utc(2026, 12, 3, 9);
final DateTime _networkAt = DateTime.utc(2026, 12, 4, 10);

ResourceData<PokemonDetail> _fromCache() => ResourceData(
  value: _pikachu,
  source: DataSource.cache,
  fetchedAt: _cachedAt,
);

ResourceData<PokemonDetail> _fromNetwork() => ResourceData(
  value: _pikachu,
  source: DataSource.network,
  fetchedAt: _networkAt,
);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
  });

  PokemonDetailCubit buildCubit({PokemonSummary? preview = _preview}) =>
      PokemonDetailCubit(id: 25, repository: repository, preview: preview);

  test('empieza en carga con la vista previa del listado', () {
    final cubit = buildCubit();

    expect(cubit.state, const DetailLoading(preview: _preview));
    cubit.close();
  });

  test(
    'mientras carga conserva la vista previa y muestra los datos al llegar',
    () async {
      final controller = StreamController<Resource<PokemonDetail>>();
      when(
        () => repository.watchDetail(25),
      ).thenAnswer((_) => controller.stream);
      final cubit = buildCubit();

      final load = cubit.load();
      expect(cubit.state, const DetailLoading(preview: _preview));

      controller.add(_fromCache());
      await pumpEventQueue();
      expect(cubit.state, DetailLoaded(detail: _pikachu, fetchedAt: _cachedAt));

      await controller.close();
      await load;
      await cubit.close();
    },
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'emite primero lo guardado y después lo remoto',
    setUp: () {
      when(
        () => repository.watchDetail(25),
      ).thenAnswer((_) => Stream.fromIterable([_fromCache(), _fromNetwork()]));
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => [
      DetailLoaded(detail: _pikachu, fetchedAt: _cachedAt),
      DetailLoaded(detail: _pikachu, fetchedAt: _networkAt),
    ],
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'un id inexistente pasa a no encontrado',
    setUp: () {
      when(() => repository.watchDetail(25)).thenAnswer(
        (_) => Stream.value(
          const ResourceFailure<PokemonDetail>(failure: NotFoundFailure()),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => const [DetailNotFound()],
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'sin datos guardados, una falla pasa a error con la vista previa',
    setUp: () {
      when(() => repository.watchDetail(25)).thenAnswer(
        (_) => Stream.value(
          const ResourceFailure<PokemonDetail>(failure: NetworkFailure()),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => const [
      DetailError(failure: NetworkFailure(), preview: _preview),
    ],
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'una falla con datos ya mostrados se queda en loaded (D36)',
    setUp: () {
      when(() => repository.watchDetail(25)).thenAnswer(
        (_) => Stream.fromIterable([
          _fromCache(),
          const ResourceFailure<PokemonDetail>(
            failure: NetworkFailure(),
            cached: _pikachu,
          ),
        ]),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => [DetailLoaded(detail: _pikachu, fetchedAt: _cachedAt)],
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'reintentar desde el error vuelve a cargar con la vista previa y termina con datos',
    setUp: () {
      when(() => repository.watchDetail(25)).thenAnswer(
        (_) => Stream.value(
          const ResourceFailure<PokemonDetail>(failure: NetworkFailure()),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.load();
      when(
        () => repository.watchDetail(25),
      ).thenAnswer((_) => Stream.value(_fromNetwork()));
      await cubit.retry();
    },
    expect: () => [
      const DetailError(failure: NetworkFailure(), preview: _preview),
      const DetailLoading(preview: _preview),
      DetailLoaded(detail: _pikachu, fetchedAt: _networkAt),
    ],
  );

  blocTest<PokemonDetailCubit, PokemonDetailState>(
    'sin vista previa, el error no la trae',
    setUp: () {
      when(() => repository.watchDetail(25)).thenAnswer(
        (_) => Stream.value(
          const ResourceFailure<PokemonDetail>(failure: UnexpectedFailure()),
        ),
      );
    },
    build: () => buildCubit(preview: null),
    act: (cubit) => cubit.load(),
    expect: () => const [DetailError(failure: UnexpectedFailure())],
  );

  test('el future de load se completa tras un retry en medio', () async {
    final stalled = StreamController<Resource<PokemonDetail>>();
    when(() => repository.watchDetail(25)).thenAnswer((_) => stalled.stream);
    final cubit = buildCubit();

    var firstDone = false;
    final first = cubit.load().then((_) => firstDone = true);
    await pumpEventQueue();
    expect(firstDone, isFalse);

    when(
      () => repository.watchDetail(25),
    ).thenAnswer((_) => Stream.value(_fromNetwork()));
    await cubit.retry();
    await first;

    expect(firstDone, isTrue);
    await cubit.close();
    await stalled.close();
  });

  test('el future de load se completa después de close', () async {
    final stalled = StreamController<Resource<PokemonDetail>>();
    when(() => repository.watchDetail(25)).thenAnswer((_) => stalled.stream);
    final cubit = buildCubit();

    final load = cubit.load();
    await pumpEventQueue();
    await cubit.close();
    await load;

    await stalled.close();
  });
}
