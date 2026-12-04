import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../helpers/fixture.dart';

/// Barrido de anchos (SC-006): el listado y el detalle, con datos, de 320 a 1920 px
/// en vertical y en horizontal, sin `RenderFlex overflowed` ni otra excepción de layout.
///
/// Se usa la fuente de prueba de `flutter_test` (más ancha que la real), así que el
/// barrido es conservador.
const List<double> _widths = [320, 360, 390, 600, 840, 1024, 1280, 1920];

/// Vertical: más alto que ancho.
Size _portrait(double width) => Size(width, width * 2);

/// Horizontal: más ancho que alto.
Size _landscape(double width) => Size(width, width * 0.5);

/// Cliente que nunca responde: los sprites quedan en su reemplazo de carga.
class _SilentHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      Completer<HttpClientRequest>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoNetworkOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _SilentHttpClient();
}

/// Nombres reales, con alguno largo, para forzar el recorte de texto.
const List<String> _names = [
  'bulbasaur',
  'ivysaur',
  'venusaur',
  'charmander',
  'charmeleon',
  'charizard',
  'squirtle',
  'wartortle',
  'blastoise',
  'caterpie',
  'metapod',
  'butterfree',
  'weedle',
  'kakuna',
  'beedrill',
  'pidgey',
  'pidgeotto',
  'pidgeot',
  'rattata',
  'raticate',
  'spearow',
  'fearow',
  'ekans',
  'arbok',
  'pikachu',
  'raichu',
  'sandshrew',
  'sandslash',
  'nidoran-f',
  'crabominable',
];

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 12);

final ListLoaded _list = ListLoaded(
  items: [
    for (var i = 0; i < _names.length; i++)
      PokemonSummary(id: i + 1, name: _names[i], spriteUrl: spriteUrl(i + 1)),
  ],
  hasMore: true,
  loadMore: LoadMoreStatus.idle,
  oldestFetchedAt: _fetchedAt,
);

void main() {
  late HttpOverrides? previous;
  late Directory scratch;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() {
    previous = HttpOverrides.current;
    HttpOverrides.global = _NoNetworkOverrides();
    // La caché de imágenes de mobile pide un directorio temporal.
    scratch = Directory.systemTemp.createTempSync('pokedex_overflow');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (_) async => scratch.path);
  });

  tearDownAll(() {
    HttpOverrides.global = previous;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    scratch.deleteSync(recursive: true);
  });

  final DetailLoaded detail = DetailLoaded(
    detail: PokemonDetailDto.fromApi(
      jsonDecode(fixture('pokemon_25.json')) as Map<String, dynamic>,
    ),
    fetchedAt: _fetchedAt,
  );

  Future<void> pump(
    WidgetTester tester,
    Size size,
    Widget Function() body,
  ) async {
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
          create: (_) =>
              PokemonColorCache(resolver: (_) async => const Color(0xFF2A6F97)),
          child: body(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  for (final double width in _widths) {
    for (final (String label, Size size) in [
      ('vertical', _portrait(width)),
      ('horizontal', _landscape(width)),
    ]) {
      testWidgets('listado con datos, ${width.toInt()} px $label', (
        tester,
      ) async {
        await pump(
          tester,
          size,
          () => Scaffold(
            appBar: AppBar(title: const Text('Pokédex')),
            body: PokemonListView(
              state: _list,
              onItemVisible: (_) {},
              onRetry: () {},
              onRetryLoadMore: () {},
              onOpen: (_) {},
            ),
          ),
        );

        expect(find.byType(PokemonListView), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('detalle con datos, ${width.toInt()} px $label', (
        tester,
      ) async {
        await pump(
          tester,
          size,
          () => PokemonDetailView(
            state: detail,
            onRetry: () {},
            onGoToList: () {},
            onUpdate: () {},
          ),
        );

        expect(find.byType(PokemonDetailView), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
