import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../../../../helpers/connectivity_fakes.dart';
import '../../../../helpers/locale_fakes.dart';

/// Repositorio falso: cada `watchPage` abre un stream que el test controla.
/// Así el test decide cuándo llega cada página, falla o se cierra.
class _ControlledRepository implements PokemonRepository {
  final List<int> requestedOffsets = [];
  final List<StreamController<Resource<PokemonPage>>> _all = [];
  final Map<int, StreamController<Resource<PokemonPage>>> _latest = {};

  /// Stream del último pedido hecho para [offset].
  StreamController<Resource<PokemonPage>> page(int offset) => _latest[offset]!;

  @override
  Stream<Resource<PokemonPage>> watchPage(
    int offset, {
    bool forceRefresh = false,
  }) {
    requestedOffsets.add(offset);
    final StreamController<Resource<PokemonPage>> controller =
        StreamController<Resource<PokemonPage>>();
    _all.add(controller);
    _latest[offset] = controller;
    return controller.stream;
  }

  @override
  Stream<Resource<PokemonDetail>> watchDetail(
    int id, {
    bool forceRefresh = false,
  }) => throw UnimplementedError('El listado no pide detalles');

  Future<void> dispose() async {
    for (final StreamController<Resource<PokemonPage>> c in _all) {
      await c.close();
    }
  }
}

final DateTime _fetchedAt = DateTime.utc(2026, 12, 4, 12);

List<PokemonSummary> _items(int offset, int count) => [
  for (var i = 1; i <= count; i++)
    PokemonSummary(
      id: offset + i,
      name: 'mon${offset + i}',
      spriteUrl: 'https://example.invalid/sprites/${offset + i}.png',
    ),
];

ResourceData<PokemonPage> _data(int offset, {int count = 30}) => ResourceData(
  value: PokemonPage(offset: offset, items: _items(offset, count)),
  source: DataSource.network,
  fetchedAt: _fetchedAt,
);

const ResourceFailure<PokemonPage> _offline = ResourceFailure(
  failure: NetworkFailure(),
);

Widget _host(PokemonRepository repository, {TextScaler? textScaler}) {
  return RepositoryProvider<PokemonColorCache>(
    create: (_) => PokemonColorCache(resolver: (_) async => null),
    child: RepositoryProvider<PokemonRepository>.value(
      value: repository,
      child: BlocProvider<ConnectivityCubit>.value(
        value: onlineConnectivityCubit(),
        child: MaterialApp(
          theme: buildLightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          builder: (BuildContext context, Widget? child) => textScaler == null
              ? child!
              : MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                  child: child!,
                ),
          home: withSpanishLocale(const PokemonListPage()),
        ),
      ),
    ),
  );
}

void main() {
  late _ControlledRepository repository;
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('es'));

  setUp(() {
    repository = _ControlledRepository();
  });

  tearDown(() async {
    await repository.dispose();
  });

  /// Pantalla de un teléfono, para que la lista tenga un alto real.
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Baja hasta el final de lo que haya en la lista.
  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -10000));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('carga, después muestra la lista de la primera página', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(_host(repository));

    expect(find.byType(ListSkeleton), findsOneWidget);
    expect(find.byType(PokemonCard), findsNothing);

    repository.page(0).add(_data(0));
    await tester.pump();

    expect(find.byType(ListSkeleton), findsNothing);
    expect(find.text('#001'), findsOneWidget);
    expect(find.text('Mon1'), findsOneWidget);
  });

  testWidgets(
    'error al cargar la primera página: reintentar y luego la lista',
    (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_offline);
      await tester.pump();

      expect(find.text(l10n.errorNoConnectionTitle), findsOneWidget);
      expect(find.text(l10n.retry), findsOneWidget);

      await tester.tap(find.text(l10n.retry));
      await tester.pump();

      expect(find.byType(ListSkeleton), findsOneWidget);
      expect(repository.requestedOffsets, [0, 0]);

      repository.page(0).add(_data(0));
      await tester.pump();

      expect(find.text(l10n.errorNoConnectionTitle), findsNothing);
      expect(find.text('#001'), findsOneWidget);
    },
  );

  testWidgets('sin Pokémon en la respuesta muestra el estado vacío', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(_host(repository));

    repository.page(0).add(_data(0, count: 0));
    await tester.pump();

    expect(find.text(l10n.emptyTitle), findsOneWidget);
    expect(find.byType(ListErrorView), findsNothing);
    expect(find.byType(PokemonCard), findsNothing);
  });

  testWidgets(
    'lo cargado no llena la pantalla: pide la página siguiente sola',
    (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0, count: 3));
      await tester.pump();
      await tester.pump();

      expect(repository.requestedOffsets, [0, 3]);
    },
  );

  testWidgets('al llegar al final de lo cargado pide la página siguiente', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(_host(repository));

    repository.page(0).add(_data(0));
    await tester.pump();

    await scrollToEnd(tester);

    expect(repository.requestedOffsets, [0, 30]);
    expect(find.byType(LoadingMoreBar), findsOneWidget);

    repository.page(30).add(_data(30));
    await tester.pump();

    expect(find.byType(LoadingMoreBar), findsNothing);
    expect(repository.requestedOffsets, [0, 30]);
  });

  testWidgets(
    'no repite la carga de la página siguiente mientras está en curso',
    (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0));
      await tester.pump();

      await scrollToEnd(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();

      expect(repository.requestedOffsets, [0, 30]);
    },
  );

  testWidgets(
    'falla al cargar más: lo cargado sigue y el reintento va al pie',
    (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0));
      await tester.pump();
      await scrollToEnd(tester);

      repository.page(30).add(_offline);
      await tester.pump();

      expect(find.text(l10n.loadMoreOffline), findsOneWidget);
      expect(find.byType(PokemonCard), findsWidgets);
      expect(find.byType(LoadingMoreBar), findsNothing);

      await scrollToEnd(tester);
      await tester.tap(find.text(l10n.retry));
      await tester.pump();

      expect(repository.requestedOffsets, [0, 30, 30]);
      expect(find.text(l10n.loadMoreOffline), findsNothing);

      repository.page(30).add(_data(30));
      await tester.pump();

      expect(find.text(l10n.loadMoreOffline), findsNothing);
      expect(find.text(l10n.retry), findsNothing);
    },
  );

  testWidgets(
    'al final de la Pokédex no pide más y muestra el fin de la lista',
    (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0, count: 1025));
      await tester.pump();

      for (
        var i = 0;
        i < 300 && find.text(l10n.endOfList).evaluate().isEmpty;
        i++
      ) {
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -3000),
        );
        await tester.pump();
      }

      expect(find.text(l10n.endOfList), findsOneWidget);
      expect(repository.requestedOffsets, [0]);
    },
  );

  /// Cuántas tarjetas caben en la primera fila: las que comparten su posición vertical.
  int columnsInFirstRow(WidgetTester tester) {
    final Finder cards = find.byType(PokemonCard);
    final double firstTop = tester.getTopLeft(cards.first).dy;
    var columns = 0;
    for (var i = 0; i < cards.evaluate().length; i++) {
      if ((tester.getTopLeft(cards.at(i)).dy - firstTop).abs() < 1) columns++;
    }
    return columns;
  }

  void useViewSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  for (final (double width, int columns) in [(400, 1), (700, 2), (1600, 3)]) {
    testWidgets('a ${width.toInt()} px muestra $columns columna(s)', (
      tester,
    ) async {
      useViewSize(tester, Size(width, 900));
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0));
      await tester.pump();
      await tester.pump();

      expect(columnsInFirstRow(tester), columns);
    });
  }

  testWidgets('a 1600 px el contenido se centra en 1200 px de ancho', (
    tester,
  ) async {
    useViewSize(tester, const Size(1600, 900));
    await tester.pumpWidget(_host(repository));

    repository.page(0).add(_data(0));
    await tester.pump();
    await tester.pump();

    // El scroll ocupa todo el ancho; las tarjetas arrancan en (1600 - 1168) / 2.
    expect(tester.getSize(find.byType(CustomScrollView)).width, 1600);
    expect(tester.getRect(find.byType(PokemonCard).first).left, 216);
  });

  testWidgets('al rotar (cambiar el ancho) no se pierde la posición', (
    tester,
  ) async {
    useViewSize(tester, const Size(400, 800));
    await tester.pumpWidget(_host(repository));

    repository.page(0).add(_data(0));
    await tester.pump();
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();

    final Finder scrollable = find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    );
    final double before = tester
        .state<ScrollableState>(scrollable)
        .position
        .pixels;
    expect(before, greaterThan(0));

    useViewSize(tester, const Size(700, 800));
    await tester.pump();
    await tester.pump();

    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    expect(find.byType(PokemonCard), findsWidgets);
  });

  testWidgets(
    "la rueda del mouse sobre el margen lateral desplaza el listado a 1600 px",
    (tester) async {
      useViewSize(tester, const Size(1600, 900));
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0, count: 60));
      await tester.pump();
      await tester.pump();

      final Finder scrollable = find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      );
      final TestPointer mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(const Offset(50, 400)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 300)));
      await tester.pump();

      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
      );
    },
  );

  testWidgets("con texto al doble la tarjeta crece sin desbordar", (
    tester,
  ) async {
    useViewSize(tester, const Size(700, 900));
    await tester.pumpWidget(
      _host(repository, textScaler: const TextScaler.linear(2)),
    );

    repository.page(0).add(_data(0));
    await tester.pump();
    await tester.pump();

    expect(tester.getSize(find.byType(PokemonCard).first).height, 240);
  });

  testWidgets(
    'al rotar, el Pokémon que estaba arriba sigue visible (V14, US4)',
    (tester) async {
      useViewSize(tester, const Size(400, 800));
      await tester.pumpWidget(_host(repository));

      repository.page(0).add(_data(0, count: 60));
      await tester.pump();
      await tester.pump();

      final Finder scrollable = find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text(formatNumber(30)),
        200,
        scrollable: scrollable,
      );
      await tester.pump();

      useViewSize(tester, const Size(800, 400));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      final Rect card = tester.getRect(find.text(formatNumber(30)));
      expect(card.top, lessThan(400));
      expect(card.bottom, greaterThan(0));
    },
  );

  testWidgets(
    'Tab desde el inicio llega a la primera tarjeta, pasando por el globo y Refrescar (V15, FR-025, D39)',
    (tester) async {
      // Web y escritorio muestran el botón Refrescar en la barra (D5).
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        usePhoneSize(tester);
        await tester.pumpWidget(_host(repository));

        repository.page(0).add(_data(0));
        await tester.pump();
        await tester.pump();

        // Globo de idioma, después Refrescar, después la primera tarjeta.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusedCardId(), isNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusedCardId(), isNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusedCardId(), 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'Enter sobre una tarjeta enfocada abre su detalle (V15, FR-025)',
    (tester) async {
      usePhoneSize(tester);
      PokemonSummary? opened;
      await tester.pumpWidget(
        _listViewHost(
          items: _items(0, 5),
          onOpen: (PokemonSummary summary) => opened = summary,
        ),
      );
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusedCardId(), 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(opened?.id, 1);
    },
  );

  testWidgets('la tarjeta se expone en semántica como botón enfocable', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(_listViewHost(items: _items(0, 2), onOpen: (_) {}));
    await tester.pump();

    final SemanticsNode node = tester.getSemantics(
      find.byType(PokemonCard).first,
    );
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isFocusable, isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
  });
}

/// Número de la tarjeta que tiene el foco, o null si el foco no está en una tarjeta.
int? _focusedCardId() {
  final BuildContext? context = FocusManager.instance.primaryFocus?.context;
  return context?.findAncestorWidgetOfExactType<PokemonCard>()?.summary.id;
}

/// Solo el listado (sin barra ni Cubit de página), para probar la tarjeta y su foco.
Widget _listViewHost({
  required List<PokemonSummary> items,
  required ValueChanged<PokemonSummary> onOpen,
}) {
  return RepositoryProvider<PokemonColorCache>(
    create: (_) => PokemonColorCache(resolver: (_) async => null),
    child: MaterialApp(
      theme: buildLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: PokemonListView(
          state: ListLoaded(
            items: items,
            hasMore: false,
            loadMore: LoadMoreStatus.idle,
            oldestFetchedAt: _fetchedAt,
          ),
          onItemVisible: (_) {},
          onRetry: () {},
          onRetryLoadMore: () {},
          onOpen: onOpen,
        ),
      ),
    ),
  );
}
