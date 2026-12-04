import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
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
  stats: <BaseStat>[],
  abilities: <Ability>[],
  artworkUrl: 'https://example.invalid/25.png',
);

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('es'));
  late _MockRepository repository;
  late FakeConnectivity connectivity;

  setUp(() {
    repository = _MockRepository();
    connectivity = FakeConnectivity();
    when(() => repository.watchDetail(25)).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.value(
        ResourceData(
          value: _pikachu,
          source: DataSource.cache,
          fetchedAt: DateTime.utc(2026, 12, 4, 12),
        ),
      ),
    );
    when(() => repository.watchDetail(25, forceRefresh: true)).thenAnswer(
      (_) => Stream<Resource<PokemonDetail>>.value(
        ResourceData(
          value: _pikachu,
          source: DataSource.network,
          fetchedAt: DateTime.utc(2026, 12, 4, 13),
        ),
      ),
    );
  });

  tearDown(() async {
    await connectivity.dispose();
  });

  testWidgets(
    'en escritorio, el botón Refrescar vuelve a consultar el detalle',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final PokemonDetailCubit cubit = PokemonDetailCubit(
        id: 25,
        repository: repository,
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
            value: connectivity.cubit,
            child: BlocProvider<PokemonDetailCubit>.value(
              value: cubit,
              child: const PokemonDetailPage(),
            ),
          ),
        ),
      );
      unawaited(cubit.load());
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text(l10n.refresh));
      await tester.pump();
      await tester.pump();

      verify(() => repository.watchDetail(25, forceRefresh: true)).called(1);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'en layout ancho, deslizar hacia abajo vuelve a consultar el detalle',
    (WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final PokemonDetailCubit cubit = PokemonDetailCubit(
        id: 25,
        repository: repository,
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
            value: connectivity.cubit,
            child: BlocProvider<PokemonDetailCubit>.value(
              value: cubit,
              child: const PokemonDetailPage(),
            ),
          ),
        ),
      );
      unawaited(cubit.load());
      await tester.pump();
      await tester.pump();

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();

      verify(() => repository.watchDetail(25, forceRefresh: true)).called(1);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
