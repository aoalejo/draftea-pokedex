import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';

class _MockRepository extends Mock implements PokemonRepository {}

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 12);

PokemonPage _page(int offset) => PokemonPage(
  offset: offset,
  items: <PokemonSummary>[
    for (var id = offset + 1; id <= offset + 30; id++)
      PokemonSummary(
        id: id,
        name: 'p$id',
        spriteUrl: 'https://example.invalid/$id.png',
      ),
  ],
);

ResourceData<PokemonPage> _network(int offset) => ResourceData<PokemonPage>(
  value: _page(offset),
  source: DataSource.network,
  fetchedAt: _fetchedAt,
);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
  });

  test(
    'refrescar con la página siguiente en camino no deja un salto en la lista',
    () async {
      // Ya cargadas: #1–30 y #31–60.
      when(
        () => repository.watchPage(0),
      ).thenAnswer((_) => Stream.value(_network(0)));
      when(
        () => repository.watchPage(30),
      ).thenAnswer((_) => Stream.value(_network(30)));
      // Lo que llega durante el refresco: lo controla el test.
      final refreshed = StreamController<Resource<PokemonPage>>();
      final nextPage = StreamController<Resource<PokemonPage>>.broadcast();
      when(
        () => repository.watchPage(0, forceRefresh: true),
      ).thenAnswer((_) => refreshed.stream);
      when(() => repository.watchPage(60)).thenAnswer((_) => nextPage.stream);

      final cubit = PokemonListCubit(repository: repository);
      await cubit.load();
      cubit.onItemVisible(25);
      await Future<void>.delayed(Duration.zero);
      expect((cubit.state as ListLoaded).items, hasLength(60));

      // La persona está al final y refresca; mientras tanto la lista sigue a la vista.
      final refresh = cubit.refresh();
      cubit.onItemVisible(59);
      await Future<void>.delayed(Duration.zero);

      refreshed.add(_network(0));
      await refreshed.close();
      await refresh;
      // Si se pidió la página siguiente durante el refresco, llega ahora.
      nextPage.add(_network(60));
      await nextPage.close();
      await Future<void>.delayed(Duration.zero);

      final items = (cubit.state as ListLoaded).items;
      // Después de #30 viene #31, nunca #61.
      if (items.length > 30) expect(items[30].id, 31);
      for (var i = 1; i < items.length; i++) {
        expect(items[i].id, items[i - 1].id + 1, reason: 'salto en $i');
      }
      await cubit.close();
    },
  );

  test(
    'refrescar con una página siguiente ya pedida deja exactamente #1–30',
    () async {
      when(
        () => repository.watchPage(0),
      ).thenAnswer((_) => Stream.value(_network(0)));
      // La página 2 queda en camino: el stream lo controla el test.
      final nextPage = StreamController<Resource<PokemonPage>>.broadcast();
      when(() => repository.watchPage(30)).thenAnswer((_) => nextPage.stream);
      final refreshed = StreamController<Resource<PokemonPage>>();
      when(
        () => repository.watchPage(0, forceRefresh: true),
      ).thenAnswer((_) => refreshed.stream);

      final cubit = PokemonListCubit(repository: repository);
      await cubit.load();
      cubit.onItemVisible(25);
      await Future<void>.delayed(Duration.zero);

      final refresh = cubit.refresh();
      refreshed.add(_network(0));
      await refreshed.close();
      await refresh;
      // La página vieja llega después del rearmado: no debe agregarse.
      nextPage.add(_network(30));
      await nextPage.close();
      await Future<void>.delayed(Duration.zero);

      final ids = (cubit.state as ListLoaded).items.map((item) => item.id);
      expect(ids.toList(), [for (var id = 1; id <= 30; id++) id]);
      await cubit.close();
    },
  );
}
