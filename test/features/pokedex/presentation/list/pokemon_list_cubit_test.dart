import 'dart:math';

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

final _t0 = DateTime.utc(2026, 12, 4, 12);
const _network = NetworkFailure();

List<PokemonSummary> _items(int offset, [int count = 30]) => [
  for (var i = 1; i <= count; i++)
    PokemonSummary(
      id: offset + i,
      name: 'p${offset + i}',
      spriteUrl: 'u${offset + i}',
    ),
];

ResourceData<PokemonPage> _data(
  int offset, {
  int count = 30,
  DateTime? at,
  DataSource source = DataSource.network,
}) => ResourceData(
  value: PokemonPage(offset: offset, items: _items(offset, count)),
  source: source,
  fetchedAt: at ?? _t0,
);

final _first = _items(0);
final _two = [..._items(0), ..._items(30)];

ListLoaded _loaded(
  List<PokemonSummary> items, {
  DateTime? oldest,
  bool hasMore = true,
  LoadMoreStatus more = LoadMoreStatus.idle,
  Failure? failure,
}) => ListLoaded(
  items: items,
  hasMore: hasMore,
  loadMore: more,
  loadMoreFailure: failure,
  oldestFetchedAt: oldest ?? _t0,
);

void main() {
  late _MockRepository repo;

  void stub(int offset, Stream<Resource<PokemonPage>> Function() stream) =>
      when(() => repo.watchPage(offset)).thenAnswer((_) => stream());

  PokemonListCubit cubit() => PokemonListCubit(repository: repo);

  Future<void> untilLength(PokemonListCubit c, int length) =>
      c.stream.firstWhere((s) => s is ListLoaded && s.items.length == length);

  setUp(() {
    repo = _MockRepository();
  });

  group('carga inicial', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'emite la primera página con su antigüedad',
      setUp: () => stub(0, () => Stream.value(_data(0))),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const ListLoading(), _loaded(_first, oldest: _t0)],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'emite vacío cuando la página no trae ítems',
      setUp: () => stub(0, () => Stream.value(_data(0, count: 0))),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const ListLoading(), const ListEmpty()],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'emite error cuando falla sin datos',
      setUp: () =>
          stub(0, () => Stream.value(const ResourceFailure(failure: _network))),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const ListLoading(), const ListError(_network)],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'reintenta desde el error y termina en la lista',
      setUp: () {
        var calls = 0;
        when(() => repo.watchPage(0)).thenAnswer((_) {
          calls++;
          return Stream.value(
            calls == 1 ? const ResourceFailure(failure: _network) : _data(0),
          );
        });
      },
      build: cubit,
      act: (c) async {
        c.load();
        await c.stream.firstWhere((s) => s is ListError);
        c.retry();
      },
      expect: () => [
        const ListLoading(),
        const ListError(_network),
        const ListLoading(),
        _loaded(_first, oldest: _t0),
      ],
    );
  });

  group('cargar más', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'pide la página siguiente en el ítem 20 de 30 y agrega ítems',
      setUp: () {
        stub(0, () => Stream.value(_data(0)));
        stub(30, () => Stream.value(_data(30)));
      },
      build: cubit,
      act: (c) async {
        c.load();
        await untilLength(c, 30);
        c.onItemVisible(20);
        await untilLength(c, 60);
      },
      expect: () => [
        const ListLoading(),
        _loaded(_first, oldest: _t0),
        _loaded(_first, oldest: _t0, more: LoadMoreStatus.loading),
        _loaded(_two, oldest: _t0),
      ],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'no pide nada antes del ítem 20 de 30',
      setUp: () => stub(0, () => Stream.value(_data(0))),
      build: cubit,
      act: (c) async {
        c.load();
        await untilLength(c, 30);
        c.onItemVisible(19);
      },
      expect: () => [const ListLoading(), _loaded(_first, oldest: _t0)],
      verify: (_) => verifyNever(() => repo.watchPage(30)),
    );

    test('termina cuando la última página llega al #1025', () async {
      when(() => repo.watchPage(any())).thenAnswer((invocation) {
        final offset = invocation.positionalArguments.first as int;
        return Stream.value(_data(offset, count: min(30, 1025 - offset)));
      });
      final c = cubit();

      c.load();
      await c.stream.firstWhere((s) => s is ListLoaded);
      while (c.state is ListLoaded && (c.state as ListLoaded).hasMore) {
        final before = (c.state as ListLoaded).items.length;
        c.onItemVisible(before - 1);
        await c.stream.firstWhere(
          (s) => s is ListLoaded && s.items.length > before,
        );
      }

      expect(
        c.state,
        isA<ListLoaded>().having((s) => s.items.length, 'items', 1025),
      );
      verify(() => repo.watchPage(any())).called(35);
      await c.close();
    });
  });
}
