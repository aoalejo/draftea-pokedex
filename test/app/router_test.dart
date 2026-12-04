import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/router.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/detail/not_found_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../helpers/connectivity_fakes.dart';

class _MockRepository extends Mock implements PokemonRepository {}

void main() {
  late _MockRepository repository;
  late GoRouter router;

  setUp(() {
    repository = _MockRepository();
    // Nunca emite: la página queda en carga y no molesta a los tests de ruta.
    when(
      () =>
          repository.watchPage(any(), forceRefresh: any(named: 'forceRefresh')),
    ).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.fromFuture(
        Completer<Resource<PokemonPage>>().future,
      ),
    );
    when(
      () => repository.watchDetail(
        any(),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.fromFuture(
        Completer<Resource<PokemonDetail>>().future,
      ),
    );
    router = buildRouter();
  });

  tearDown(() {
    router.dispose();
  });

  Future<void> pumpAt(WidgetTester tester, String location) async {
    await tester.pumpWidget(
      RepositoryProvider<PokemonRepository>.value(
        value: repository,
        child: BlocProvider<ConnectivityCubit>.value(
          value: onlineConnectivityCubit(),
          child: MaterialApp.router(
            theme: buildLightTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('es'),
            routerConfig: router,
          ),
        ),
      ),
    );
    router.go(location);
    await tester.pump();
    // Espera la transición de página; el listado de debajo sigue animando.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('un id válido abre el detalle y consulta el repositorio', (
    tester,
  ) async {
    await pumpAt(tester, '/pokemon/25');

    expect(find.byType(PokemonDetailPage), findsOneWidget);
    expect(find.byType(NotFoundPage), findsNothing);
    verify(() => repository.watchDetail(25)).called(1);
  });

  for (final String location in <String>[
    '/pokemon/abc',
    '/pokemon/0',
    '/pokemon/-1',
    '/pokemon/123456',
  ]) {
    testWidgets('$location no es un id válido: "no encontrado" sin consultar', (
      tester,
    ) async {
      await pumpAt(tester, location);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.byType(PokemonDetailPage), findsNothing);
      verifyNever(
        () => repository.watchDetail(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
    });
  }

  testWidgets('una ruta desconocida lleva a "no encontrado"', (tester) async {
    await pumpAt(tester, '/algo/que/no/existe');

    expect(find.byType(NotFoundPage), findsOneWidget);
    verifyNever(
      () => repository.watchDetail(
        any(),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    );
  });

  testWidgets('"Ir al listado" vuelve a la lista', (tester) async {
    await pumpAt(tester, '/pokemon/abc');

    await tester.tap(find.text('Ir al listado'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(PokemonListPage), findsOneWidget);
    expect(find.byType(NotFoundPage), findsNothing);
  });

  testWidgets('push al detalle refleja la ruta en la URL, y pop vuelve a /', (
    tester,
  ) async {
    await pumpAt(tester, '/');

    router.push(
      '/pokemon/2',
      extra: const PokemonSummary(
        id: 2,
        name: 'ivysaur',
        spriteUrl: 'https://example.invalid/2-sprite.png',
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(router.routeInformationProvider.value.uri.path, '/pokemon/2');
    // La transición de página tarda más que la espera de pumpAt.
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(PokemonDetailPage), findsOneWidget);

    router.pop();
    await tester.pump(const Duration(seconds: 3));

    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(find.byType(PokemonListPage), findsOneWidget);
  });
}
