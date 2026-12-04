import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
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
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../helpers/connectivity_fakes.dart';
import '../helpers/locale_fakes.dart';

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
  });

  tearDown(() {
    router.dispose();
  });

  /// Arma la app con [buildRouter] real. [initialRoute] es la ruta con la que
  /// el navegador abre la app (en web, la parte después del `#`): es el link directo.
  Future<void> pumpApp(WidgetTester tester, {String initialRoute = '/'}) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = initialRoute;
    router = buildRouter();
    await tester.pumpWidget(
      RepositoryProvider<PokemonRepository>.value(
        value: repository,
        child: RepositoryProvider<PokemonColorCache>.value(
          value: PokemonColorCache(
            resolver: (ImageProvider image) async => null,
          ),
          child: BlocProvider<ConnectivityCubit>.value(
            value: onlineConnectivityCubit(),
            child: MaterialApp.router(
              builder: spanishLocaleBuilder(),
              theme: buildLightTheme(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('es'),
              routerConfig: router,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Espera la transición de página; el listado de debajo sigue animando.
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pumpAt(WidgetTester tester, String location) async {
    await pumpApp(tester);
    router.go(location);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Simula el atrás o adelante del navegador: el motor manda la nueva ubicación
  /// por el canal de navegación, igual que hace al cambiar el historial.
  Future<void> browserNavigate(WidgetTester tester, String location) async {
    final ByteData message = const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', <String, Object?>{
        'location': location,
        'state': null,
      }),
    );
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      message,
      (ByteData? _) {},
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
  }

  const PokemonSummary ivysaur = PokemonSummary(
    id: 2,
    name: 'ivysaur',
    spriteUrl: 'https://example.invalid/2-sprite.png',
  );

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

  testWidgets(
    'un link directo a /pokemon/25 abre el detalle sin pasar por el listado',
    (tester) async {
      await pumpApp(tester, initialRoute: '/pokemon/25');

      expect(router.routeInformationProvider.value.uri.path, '/pokemon/25');
      expect(find.byType(PokemonDetailPage), findsOneWidget);
      expect(find.byType(PokemonListPage), findsNothing);
      verify(() => repository.watchDetail(25)).called(1);
      verifyNever(
        () => repository.watchPage(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
    },
  );

  testWidgets(
    'atrás y adelante del navegador recorren / y /pokemon/2 con la URL coherente',
    (tester) async {
      await pumpApp(tester);
      router.push('/pokemon/2', extra: ivysaur);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(router.routeInformationProvider.value.uri.path, '/pokemon/2');
      expect(find.byType(PokemonDetailPage), findsOneWidget);

      await browserNavigate(tester, '/');

      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.byType(PokemonListPage), findsOneWidget);
      expect(find.byType(PokemonDetailPage), findsNothing);

      await browserNavigate(tester, '/pokemon/2');

      expect(router.routeInformationProvider.value.uri.path, '/pokemon/2');
      expect(find.byType(PokemonDetailPage), findsOneWidget);
      expect(find.byType(PokemonListPage), findsNothing);
    },
  );

  testWidgets(
    'volver del detalle conserva la posición y lo cargado del listado',
    (tester) async {
      final DateTime fetchedAt = DateTime.utc(2026, 12, 4, 12);
      when(
        () => repository.watchPage(0, forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer(
        (_) => Stream<Resource<PokemonPage>>.value(
          ResourceData<PokemonPage>(
            value: PokemonPage(
              offset: 0,
              items: <PokemonSummary>[
                for (var i = 1; i <= 40; i++)
                  PokemonSummary(
                    id: i,
                    name: 'pokemon-$i',
                    spriteUrl: 'https://example.invalid/$i-sprite.png',
                  ),
              ],
            ),
            source: DataSource.network,
            fetchedAt: fetchedAt,
          ),
        ),
      );
      await pumpApp(tester);

      final ScrollPosition before = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      before.jumpTo(300);
      await tester.pump();

      router.push('/pokemon/2', extra: ivysaur);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(PokemonDetailPage), findsOneWidget);

      router.pop();
      await tester.pump(const Duration(seconds: 3));

      expect(find.byType(PokemonListPage), findsOneWidget);
      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        300,
      );
      expect(find.byType(PokemonCard), findsWidgets);
      verify(
        () => repository.watchPage(0, forceRefresh: any(named: 'forceRefresh')),
      ).called(1);
    },
  );
}
