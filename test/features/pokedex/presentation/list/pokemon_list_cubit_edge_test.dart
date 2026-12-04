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

final _t0 = DateTime.utc(2026, 12, 4, 12);
final _t1 = _t0.add(const Duration(hours: 1));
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
  late Completer<Resource<PokemonPage>> gate;

  void stub(int offset, Stream<Resource<PokemonPage>> Function() stream) =>
      when(() => repo.watchPage(offset)).thenAnswer((_) => stream());

  PokemonListCubit cubit() => PokemonListCubit(repository: repo);

  Future<void> untilLength(PokemonListCubit c, int length) =>
      c.stream.firstWhere((s) => s is ListLoaded && s.items.length == length);

  setUp(() {
    repo = _MockRepository();
    gate = Completer<Resource<PokemonPage>>();
  });

  group('cargar más (casos borde)', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'falla al cargar más sin perder ítems y reintenta desde el pie',
      setUp: () {
        stub(0, () => Stream.value(_data(0)));
        var calls = 0;
        when(() => repo.watchPage(30)).thenAnswer((_) {
          calls++;
          return Stream.value(
            calls == 1 ? const ResourceFailure(failure: _network) : _data(30),
          );
        });
      },
      build: cubit,
      act: (c) async {
        c.load();
        await untilLength(c, 30);
        c.onItemVisible(20);
        await c.stream.firstWhere(
          (s) => s is ListLoaded && s.loadMore == LoadMoreStatus.failed,
        );
        c.retryLoadMore();
        await untilLength(c, 60);
      },
      expect: () => [
        const ListLoading(),
        _loaded(_first, oldest: _t0),
        _loaded(_first, oldest: _t0, more: LoadMoreStatus.loading),
        _loaded(
          _first,
          oldest: _t0,
          more: LoadMoreStatus.failed,
          failure: _network,
        ),
        _loaded(_first, oldest: _t0, more: LoadMoreStatus.loading),
        _loaded(_two, oldest: _t0),
      ],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'no pide dos veces mientras una carga está en curso',
      setUp: () {
        stub(0, () => Stream.value(_data(0)));
        stub(30, () => Stream.fromFuture(gate.future));
      },
      build: cubit,
      act: (c) async {
        c.load();
        await untilLength(c, 30);
        c.onItemVisible(20);
        c.onItemVisible(25);
        c.onItemVisible(29);
        gate.complete(_data(30));
        await untilLength(c, 60);
      },
      expect: () => [
        const ListLoading(),
        _loaded(_first, oldest: _t0),
        _loaded(_first, oldest: _t0, more: LoadMoreStatus.loading),
        _loaded(_two, oldest: _t0),
      ],
      verify: (_) => verify(() => repo.watchPage(30)).called(1),
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'oldestFetchedAt es el mínimo entre las páginas cargadas',
      setUp: () {
        stub(0, () => Stream.value(_data(0, at: _t1)));
        stub(30, () => Stream.value(_data(30, at: _t0)));
      },
      build: cubit,
      act: (c) async {
        c.load();
        await untilLength(c, 30);
        c.onItemVisible(20);
        await untilLength(c, 60);
      },
      verify: (c) => expect((c.state as ListLoaded).oldestFetchedAt, _t0),
    );
  });

  group('datos repetidos de la caché (D36)', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'ignora el cached repetido de una falla después de un dato',
      setUp: () => stub(
        0,
        () => Stream.fromIterable([
          _data(0, source: DataSource.cache),
          ResourceFailure(failure: _network, cached: _data(0).value),
        ]),
      ),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const ListLoading(), _loaded(_first, oldest: _t0)],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'reemplaza la página de caché cuando llega la de red',
      setUp: () => stub(
        0,
        () => Stream.fromIterable([
          _data(0, at: _t0, source: DataSource.cache),
          _data(0, at: _t1),
        ]),
      ),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [
        const ListLoading(),
        _loaded(_first, oldest: _t0),
        _loaded(_first, oldest: _t1),
      ],
    );
  });

  group('futuros de load, retry y retryLoadMore', () {
    test('load() completa cuando el stream termina', () async {
      stub(0, () => Stream.value(_data(0)));
      final c = cubit();

      await expectLater(c.load(), completes);
      await c.close();
    });

    test('load() completa cuando llega la falla', () async {
      stub(0, () => Stream.value(const ResourceFailure(failure: _network)));
      final c = cubit();

      await expectLater(c.load(), completes);
      await c.close();
    });

    test('close() completa el load() que estaba en curso', () async {
      stub(0, () => Stream.fromFuture(gate.future));
      final c = cubit();

      final pending = c.load();
      await c.close();

      await expectLater(pending, completes);
    });

    test('retry() completa el load() anterior al cancelarlo', () async {
      stub(0, () => Stream.fromFuture(gate.future));
      final c = cubit();
      final first = c.load();

      stub(0, () => Stream.value(_data(0)));
      await c.retry();

      await expectLater(first, completes);
      await c.close();
    });

    test('retryLoadMore() completa cuando termina la página', () async {
      stub(0, () => Stream.value(_data(0)));
      stub(30, () => Stream.value(const ResourceFailure(failure: _network)));
      final c = cubit();
      await c.load();
      c.onItemVisible(20);
      await c.stream.firstWhere(
        (s) => s is ListLoaded && s.loadMore == LoadMoreStatus.failed,
      );

      stub(30, () => Stream.value(_data(30)));
      await expectLater(c.retryLoadMore(), completes);

      expect((c.state as ListLoaded).items, hasLength(60));
      await c.close();
    });
  });

  group('stream que se cierra sin emitir', () {
    test('la carga inicial pasa a error inesperado', () async {
      stub(0, () => const Stream<Resource<PokemonPage>>.empty());
      final c = cubit();

      await c.load();

      expect(c.state, const ListError(UnexpectedFailure()));
      await c.close();
    });

    test('cargar más vuelve a idle sin perder ítems', () async {
      stub(0, () => Stream.value(_data(0)));
      stub(30, () => const Stream<Resource<PokemonPage>>.empty());
      final c = cubit();
      await c.load();

      c.onItemVisible(20);
      await Future<void>.delayed(Duration.zero);

      expect(c.state, _loaded(_first, oldest: _t0));
      await c.close();
    });
  });
}
