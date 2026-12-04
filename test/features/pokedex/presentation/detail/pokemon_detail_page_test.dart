import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_header.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_skeleton.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../../../../helpers/connectivity_fakes.dart';
import '../../../../helpers/locale_fakes.dart';

class _MockRepository extends Mock implements PokemonRepository {}

const PokemonDetail _pikachu = PokemonDetail(
  id: 25,
  name: 'pikachu',
  types: <PokemonType>[PokemonType.electric],
  heightDecimeters: 4,
  weightHectograms: 60,
  stats: <BaseStat>[
    BaseStat(kind: StatKind.hp, value: 35),
    BaseStat(kind: StatKind.attack, value: 55),
    BaseStat(kind: StatKind.defense, value: 40),
    BaseStat(kind: StatKind.specialAttack, value: 50),
    BaseStat(kind: StatKind.specialDefense, value: 50),
    BaseStat(kind: StatKind.speed, value: 90),
  ],
  abilities: <Ability>[
    Ability(name: 'static', isHidden: false),
    Ability(name: 'lightning-rod', isHidden: true),
  ],
  artworkUrl: 'https://example.invalid/25.png',
);

const PokemonSummary _preview = PokemonSummary(
  id: 25,
  name: 'pikachu',
  spriteUrl: 'https://example.invalid/25-sprite.png',
);

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 10);

void main() {
  late _MockRepository repository;
  late StreamController<Resource<PokemonDetail>> responses;

  setUp(() {
    repository = _MockRepository();
    // Broadcast: el Cubit se vuelve a suscribir al reintentar.
    responses = StreamController<Resource<PokemonDetail>>.broadcast();
    when(
      () => repository.watchDetail(
        any(),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) => responses.stream);
  });

  tearDown(() async {
    await responses.close();
  });

  /// Monta la página con un Cubit real, como lo hace la ruta, y arranca la carga.
  Future<PokemonDetailCubit> pumpPage(
    WidgetTester tester, {
    PokemonSummary? preview = _preview,
  }) async {
    final PokemonDetailCubit cubit = PokemonDetailCubit(
      id: 25,
      repository: repository,
      preview: preview,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        builder: spanishLocaleBuilder(),
        theme: buildLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: BlocProvider<ConnectivityCubit>.value(
          value: onlineConnectivityCubit(),
          child: BlocProvider<PokemonDetailCubit>.value(
            value: cubit,
            child: const PokemonDetailPage(),
          ),
        ),
      ),
    );
    unawaited(cubit.load());
    await tester.pump();
    return cubit;
  }

  testWidgets(
    'carga con la vista previa y esqueleto, y después muestra los datos',
    (tester) async {
      await pumpPage(tester);

      expect(find.byType(DetailHeader), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.byType(DetailSkeleton), findsOneWidget);
      expect(find.text('Habilidades'), findsNothing);

      responses.add(
        ResourceData(
          value: _pikachu,
          source: DataSource.network,
          fetchedAt: _fetchedAt,
        ),
      );
      await tester.pump();

      expect(find.byType(DetailSkeleton), findsNothing);
      expect(find.text('Estadísticas'), findsOneWidget);
      expect(find.text('Habilidades'), findsOneWidget);
      expect(find.text('Oculta'), findsOneWidget);
      expect(find.text('Eléctrico'), findsOneWidget);
    },
  );

  testWidgets(
    'error sin datos muestra "Reintentar" y el reintento vuelve a consultar',
    (tester) async {
      await pumpPage(tester, preview: null);

      responses.add(
        const ResourceFailure<PokemonDetail>(failure: NetworkFailure()),
      );
      await tester.pump();

      expect(find.text('No hay conexión'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      verify(() => repository.watchDetail(25)).called(1);

      await tester.tap(find.text('Reintentar'));
      // El reintento cancela la suscripción (async) antes de volver a consultar.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(find.byType(DetailSkeleton), findsOneWidget);
      verify(() => repository.watchDetail(25)).called(1);
    },
  );

  testWidgets('no encontrado muestra el mensaje sin "Reintentar"', (
    tester,
  ) async {
    await pumpPage(tester);

    responses.add(
      const ResourceFailure<PokemonDetail>(failure: NotFoundFailure()),
    );
    await tester.pump();

    expect(find.text('Pokémon no encontrado'), findsOneWidget);
    expect(find.text('Ir al listado'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  group('layout con datos (T044)', () {
    Future<void> pumpLoadedAt(WidgetTester tester, Size size) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpPage(tester);
      responses.add(
        ResourceData(
          value: _pikachu,
          source: DataSource.network,
          fetchedAt: _fetchedAt,
        ),
      );
      await tester.pump();
    }

    testWidgets(
      'en vertical angosto (390 × 844) apila la cabecera y los datos',
      (tester) async {
        await pumpLoadedAt(tester, const Size(390, 844));

        final Rect header = tester.getRect(find.byType(DetailHeader));
        final Rect stats = tester.getRect(find.text('Estadísticas'));
        expect(stats.top, greaterThanOrEqualTo(header.bottom));
      },
    );

    testWidgets('justo debajo de 840 px (839 × 900) sigue apilado', (
      tester,
    ) async {
      await pumpLoadedAt(tester, const Size(839, 900));

      final Rect header = tester.getRect(find.byType(DetailHeader));
      final Rect stats = tester.getRect(find.text('Estadísticas'));
      expect(stats.top, greaterThanOrEqualTo(header.bottom));
    });

    testWidgets('desde 840 px de ancho pasa a dos columnas', (tester) async {
      await pumpLoadedAt(tester, const Size(840, 900));

      final Rect header = tester.getRect(find.byType(DetailHeader));
      final Rect stats = tester.getRect(find.text('Estadísticas'));
      expect(stats.left, greaterThanOrEqualTo(header.right));
      expect(stats.top, lessThan(header.bottom));
    });

    testWidgets('en horizontal (844 × 390) usa dos columnas', (tester) async {
      await pumpLoadedAt(tester, const Size(844, 390));

      final Rect header = tester.getRect(find.byType(DetailHeader));
      final Rect stats = tester.getRect(find.text('Estadísticas'));
      expect(stats.left, greaterThanOrEqualTo(header.right));
      expect(stats.top, lessThan(header.bottom));
    });

    testWidgets(
      'en escritorio (1280 × 800) usa dos columnas con ancho máximo',
      (tester) async {
        await pumpLoadedAt(tester, const Size(1280, 800));

        final Rect header = tester.getRect(find.byType(DetailHeader));
        final Rect stats = tester.getRect(find.text('Estadísticas'));
        expect(stats.left, greaterThanOrEqualTo(header.right));
        expect(stats.top, lessThan(header.bottom));
        // El contenido se centra en 1200 px: 40 px de margen a cada lado.
        expect(header.left, greaterThanOrEqualTo(40));
        expect(stats.right, lessThanOrEqualTo(1240));
      },
    );
  });
}
