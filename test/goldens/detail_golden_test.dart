import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../helpers/fixture.dart';

/// Reloj fijo: los goldens no dependen de la hora en que corren (D24).
final DateTime _fixedFetchedAt = DateTime.utc(2026, 12, 4, 10);

const Size _phone = Size(390, 844);
const Size _desktop = Size(1280, 800);

/// Color fijo del Pokémon en los goldens, en lugar de calcularlo de la imagen (D30).
const Color _goldenColor = Color(0xFF2A6F97);

/// Goldens de la vista pura del detalle (D24), en modo claro y con la fuente de test.
///
/// La imagen de red falla de verdad en `flutter test` (HTTP 400), así que el golden
/// muestra el reemplazo de error. Se espera a que aparezca para no depender del orden.
void main() {
  // La caché de imágenes de mobile pide un directorio temporal: se da uno propio.
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory scratch;

  setUpAll(() {
    scratch = Directory.systemTemp.createTempSync('pokedex_goldens');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (_) async => scratch.path);
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    scratch.deleteSync(recursive: true);
  });

  final DetailLoaded loaded = DetailLoaded(
    detail: PokemonDetailDto.fromApi(
      jsonDecode(fixture('pokemon_25.json')) as Map<String, dynamic>,
    ),
    fetchedAt: _fixedFetchedAt,
  );

  Future<void> pumpDetail(
    WidgetTester tester, {
    required Size size,
    required PokemonDetailState state,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        home: RepositoryProvider<PokemonColorCache>(
          create: (_) => PokemonColorCache(resolver: (_) async => _goldenColor),
          child: PokemonDetailView(
            state: state,
            onRetry: () {},
            onGoToList: () {},
            onUpdate: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    // Espera el reemplazo de error de la imagen, si la vista tiene una.
    for (
      var i = 0;
      i < 50 &&
          find.byIcon(Icons.image_not_supported_outlined).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    // Las barras de estadísticas se animan al entrar: se espera a que terminen.
    await tester.pumpAndSettle();
  }

  testWidgets('detalle con datos de Pikachu, 390 px', (tester) async {
    await pumpDetail(tester, size: _phone, state: loaded);

    await expectLater(
      find.byType(PokemonDetailView),
      matchesGoldenFile('goldens/detail_loaded_390.png'),
    );
  });

  testWidgets('detalle con datos de Pikachu, 1280 px', (tester) async {
    await pumpDetail(tester, size: _desktop, state: loaded);

    await expectLater(
      find.byType(PokemonDetailView),
      matchesGoldenFile('goldens/detail_loaded_1280.png'),
    );
  });

  testWidgets('detalle "no encontrado", 390 px', (tester) async {
    await pumpDetail(tester, size: _phone, state: const DetailNotFound());

    await expectLater(
      find.byType(PokemonDetailView),
      matchesGoldenFile('goldens/detail_not_found_390.png'),
    );
  });

  testWidgets('detalle "no encontrado", 1280 px', (tester) async {
    await pumpDetail(tester, size: _desktop, state: const DetailNotFound());

    await expectLater(
      find.byType(PokemonDetailView),
      matchesGoldenFile('goldens/detail_not_found_1280.png'),
    );
  });
}
