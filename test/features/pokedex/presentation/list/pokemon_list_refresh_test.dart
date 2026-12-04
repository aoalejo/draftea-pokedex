import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../../../../helpers/connectivity_fakes.dart';
import '../../../../helpers/locale_fakes.dart';

class _MockRepository extends Mock implements PokemonRepository {}

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 12);

PokemonPage _page() => PokemonPage(
  offset: 0,
  items: <PokemonSummary>[
    // 30 ítems llenan la pantalla de prueba: así no se pide la página siguiente.
    for (var id = 1; id <= 30; id++)
      PokemonSummary(
        id: id,
        name: 'pokemon-$id',
        spriteUrl: 'https://example.invalid/$id.png',
      ),
  ],
);

Resource<PokemonPage> _network() => ResourceData(
  value: _page(),
  source: DataSource.network,
  fetchedAt: _fetchedAt,
);

Widget _host(PokemonRepository repository, FakeConnectivity connectivity) {
  return RepositoryProvider<PokemonColorCache>(
    create: (_) => PokemonColorCache(resolver: (_) async => null),
    child: RepositoryProvider<PokemonRepository>.value(
      value: repository,
      child: BlocProvider<ConnectivityCubit>.value(
        value: connectivity.cubit,
        child: MaterialApp(
          theme: buildLightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: withSpanishLocale(const PokemonListPage()),
        ),
      ),
    ),
  );
}

/// Finge escritorio para que aparezca el botón "Refrescar" (FR-030). Cada test
/// tiene que llamar a [_resetPlatform] al final: flutter_test verifica el valor
/// antes de correr los tearDown.
void _pretendDesktop() {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
}

void _resetPlatform() {
  debugDefaultTargetPlatformOverride = null;
}

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('es'));
  late _MockRepository repository;
  late FakeConnectivity connectivity;

  setUp(() {
    repository = _MockRepository();
    connectivity = FakeConnectivity();
    // Primera carga desde la red y refresco que responde bien por defecto.
    when(
      () => repository.watchPage(0),
    ).thenAnswer((_) => Stream<Resource<PokemonPage>>.value(_network()));
    when(
      () => repository.watchPage(0, forceRefresh: true),
    ).thenAnswer((_) => Stream<Resource<PokemonPage>>.value(_network()));
  });

  tearDown(() async {
    await connectivity.dispose();
  });

  group('en escritorio', () {
    testWidgets('el botón Refrescar pide la página 1 de nuevo', (
      WidgetTester tester,
    ) async {
      _pretendDesktop();
      await tester.pumpWidget(_host(repository, connectivity));
      await tester.pump();

      await tester.tap(find.text(l10n.refresh));
      await tester.pump();

      verify(() => repository.watchPage(0, forceRefresh: true)).called(1);
      _resetPlatform();
    });
  });

  testWidgets('en táctil no hay botón Refrescar', (WidgetTester tester) async {
    await tester.pumpWidget(_host(repository, connectivity));
    await tester.pump();

    expect(find.text(l10n.refresh), findsNothing);
  });

  testWidgets('deslizar hacia abajo refresca el listado', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(repository, connectivity));
    await tester.pump();
    expect(find.byType(PokemonCard), findsWidgets);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 300),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    verify(() => repository.watchPage(0, forceRefresh: true)).called(1);
  });

  testWidgets('sin red, el refresco termina sin error y los datos quedan', (
    WidgetTester tester,
  ) async {
    _pretendDesktop();
    when(() => repository.watchPage(0, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonPage>>.value(
        ResourceFailure(failure: const NetworkFailure(), cached: _page()),
      ),
    );
    await tester.pumpWidget(_host(repository, connectivity));
    await tester.pump();

    await tester.tap(find.text(l10n.refresh));
    await tester.pump();
    await tester.pump();

    expect(find.byType(ListErrorView), findsNothing);
    expect(find.byType(PokemonCard), findsWidgets);
    _resetPlatform();
  });

  testWidgets(
    'tras un refresco que responde, "Conexión restablecida" desaparece',
    (WidgetTester tester) async {
      connectivity = FakeConnectivity(online: false);
      await tester.pumpWidget(_host(repository, connectivity));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Sin conexión, datos descargados'), findsOne);

      connectivity.setOnline(true);
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.connectionRestored), findsOne);

      await tester.tap(find.text(l10n.update));
      await tester.pump();
      await tester.pump();

      verify(() => repository.watchPage(0, forceRefresh: true)).called(1);
      expect(find.text(l10n.connectionRestored), findsNothing);
    },
  );
}
