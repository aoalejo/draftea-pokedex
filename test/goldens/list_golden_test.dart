import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Goldens del listado (D24). La vista es la pura: no hay Cubit ni repositorio.
///
/// - Sin fuente real: el texto sale con la fuente de prueba de `flutter_test`.
/// - Imagen reemplazada: ningún sprite llega. El cliente HTTP nunca responde,
///   así que cada tarjeta queda en su reemplazo de carga, siempre igual.
/// - Reloj fijo: las fechas de la lista son constantes.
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
  'nidorina',
];

final List<PokemonSummary> _sample = [
  for (var i = 0; i < _names.length; i++)
    PokemonSummary(id: i + 1, name: _names[i], spriteUrl: spriteUrl(i + 1)),
];

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 12);

/// Color fijo para todas las tarjetas: el resolver real necesita píxeles, y acá no hay imagen.
Future<Color?> _fixedTint(ImageProvider image) async => const Color(0xFF78C850);

final ListLoaded _withData = ListLoaded(
  items: _sample,
  hasMore: true,
  loadMore: LoadMoreStatus.idle,
  oldestFetchedAt: _fetchedAt,
);

const List<(String, Size)> _sizes = [
  ('390x844', Size(390, 844)),
  ('1280x800', Size(1280, 800)),
];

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

/// `cached_network_image` pide el directorio temporal para su caché de disco, y
/// en `flutter_test` ese canal no existe. Se responde con un directorio temporal.
void _mockTemporaryDirectory() {
  final Directory dir = Directory.systemTemp.createTempSync('pokedex_goldens');
  const MethodChannel channel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    channel,
    (MethodCall call) async => dir.path,
  );
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    dir.deleteSync(recursive: true);
  });
}

PokemonListView _view(PokemonListState state) => PokemonListView(
  state: state,
  onItemVisible: (_) {},
  onRetry: () {},
  onRetryLoadMore: () {},
  onOpen: (_) {},
);

Future<void> _pumpList(
  WidgetTester tester,
  PokemonListState state,
  Size size, {
  Widget? banner,
}) async {
  _mockTemporaryDirectory();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final AppLocalizations l10n = lookupAppLocalizations(const Locale('es'));
  await tester.pumpWidget(
    RepositoryProvider<PokemonColorCache>(
      create: (_) => PokemonColorCache(resolver: _fixedTint),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          appBar: AppBar(title: Text(l10n.appTitle)),
          body: banner == null
              ? _view(state)
              : Column(
                  children: <Widget>[
                    banner,
                    Expanded(child: _view(state)),
                  ],
                ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  late HttpOverrides? previous;

  setUpAll(() {
    previous = HttpOverrides.current;
    HttpOverrides.global = _NoNetworkOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = previous;
  });

  for (final (String label, Size size) in _sizes) {
    testWidgets('listado vacío $label', (tester) async {
      await _pumpList(tester, const ListEmpty(), size);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/list_empty_$label.png'),
      );
    });

    testWidgets('listado con datos $label', (tester) async {
      await _pumpList(tester, _withData, size);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/list_data_$label.png'),
      );
    });

    testWidgets('listado con error $label', (tester) async {
      await _pumpList(tester, const ListError(NetworkFailure()), size);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/list_error_$label.png'),
      );
    });
  }

  testWidgets('listado con datos y franja sin conexión 390x844', (
    tester,
  ) async {
    await _pumpList(
      tester,
      _withData,
      const Size(390, 844),
      banner: ConnectionBanner(
        state: const ConnectivityOffline(),
        age: 'hace 3 horas',
        onUpdate: () {},
      ),
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/list_offline_390x844.png'),
    );
  });
}
