import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child, PokemonColorCache colors) =>
    RepositoryProvider<PokemonColorCache>.value(
      value: colors,
      child: MaterialApp(
        theme: buildLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: Center(child: SizedBox(width: 180, child: child)),
        ),
      ),
    );

PokemonColorCache _colorsReturning(Color? color) =>
    PokemonColorCache(resolver: (ImageProvider image) async => color);

void main() {
  const PokemonSummary pikachu = PokemonSummary(
    id: 25,
    name: 'pikachu',
    spriteUrl:
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
  );

  testWidgets('muestra el nombre formateado y el número de fondo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );

    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('#025'), findsOneWidget);
  });

  testWidgets('expone la etiqueta semántica "Nombre, número n"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );

    expect(find.bySemanticsLabel('Pikachu, número 25'), findsOneWidget);
  });

  testWidgets('al tocar la tarjeta llama a onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () => taps++),
        _colorsReturning(null),
      ),
    );

    await tester.tap(find.byType(InkWell));

    expect(taps, 1);
  });

  testWidgets('sin color, la tarjeta usa el color neutro del tema', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );
    await tester.pump();

    expect(tester.widget<Card>(find.byType(Card)).color, isNull);
  });

  testWidgets('con color, tiñe la tarjeta con el 10 % de ese color', (
    tester,
  ) async {
    const Color electric = Color(0xFF2980EF);
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(electric),
      ),
    );
    await tester.pump();

    final Color surface = buildLightTheme().colorScheme.surface;
    expect(
      tester.widget<Card>(find.byType(Card)).color,
      Color.alphaBlend(electric.withValues(alpha: 0.1), surface),
    );
  });

  testWidgets('calcula el color una sola vez al volver a mostrar la tarjeta', (
    tester,
  ) async {
    var calls = 0;
    const Color electric = Color(0xFF2980EF);
    final PokemonColorCache colors = PokemonColorCache(
      resolver: (ImageProvider image) async {
        calls++;
        return electric;
      },
    );

    await tester.pumpWidget(
      _host(PokemonCard(summary: pikachu, onTap: () {}), colors),
    );
    await tester.pump();
    await tester.pumpWidget(_host(const SizedBox(), colors));
    await tester.pumpWidget(
      _host(PokemonCard(summary: pikachu, onTap: () {}), colors),
    );

    expect(calls, 1);
    expect(tester.widget<Card>(find.byType(Card)).color, isNotNull);
  });

  testWidgets('en reposo: elevación 2, sin borde de foco y cursor de mano', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );

    final Card card = tester.widget<Card>(find.byType(Card));
    expect(card.elevation, 2);
    final RoundedRectangleBorder shape = card.shape! as RoundedRectangleBorder;
    expect(shape.side, BorderSide.none);
    final BorderRadius radius = shape.borderRadius as BorderRadius;
    expect(radius.topLeft.x, greaterThan(radius.topRight.x));
    expect(
      tester.widget<InkWell>(find.byType(InkWell)).mouseCursor,
      SystemMouseCursors.click,
    );
  });

  testWidgets('el hover con mouse sube la elevación y la baja al salir', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );

    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(Card)));
    await tester.pump();
    expect(tester.widget<Card>(find.byType(Card)).elevation, 6);

    await mouse.moveTo(const Offset(1000, 1000));
    await tester.pump();
    expect(tester.widget<Card>(find.byType(Card)).elevation, 2);
  });

  testWidgets('Tab da foco con borde visible y Enter abre el detalle', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () => taps++),
        _colorsReturning(null),
      ),
    );

    expect(
      (tester.widget<Card>(find.byType(Card)).shape! as RoundedRectangleBorder)
          .side,
      BorderSide.none,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final ShapeBorder? focusedShape = tester
        .widget<Card>(find.byType(Card))
        .shape;
    expect(focusedShape, isA<RoundedRectangleBorder>());
    expect((focusedShape! as RoundedRectangleBorder).side.width, 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('la barra espaciadora también abre la tarjeta con foco', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () => taps++),
        _colorsReturning(null),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets(
    'la forma es un semicírculo a la izquierda y 12 px a la derecha',
    (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 358,
            height: 120,
            child: PokemonCard(summary: pikachu, onTap: () {}),
          ),
          _colorsReturning(null),
        ),
      );

      final RoundedRectangleBorder shape =
          tester.widget<Card>(find.byType(Card)).shape!
              as RoundedRectangleBorder;
      final BorderRadius radius = shape.borderRadius as BorderRadius;
      expect(radius.topLeft.x, 56);
      expect(radius.topRight.x, 12);
    },
  );

  testWidgets('el círculo es concéntrico con el semicírculo izquierdo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 358,
          height: 120,
          child: PokemonCard(summary: pikachu, onTap: () {}),
        ),
        _colorsReturning(null),
      ),
    );

    final Rect surface = tester.getRect(
      find
          .descendant(of: find.byType(Card), matching: find.byType(Material))
          .first,
    );
    final Finder circleFinder = find.byWidgetPredicate(
      (Widget w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle,
    );
    final Rect circle = tester.getRect(circleFinder);

    expect(circle.center.dx, closeTo(surface.left + surface.height / 2, 0.5));
    expect(circle.center.dy, closeTo(surface.center.dy, 0.5));

    final RoundedRectangleBorder shape =
        tester.widget<Card>(find.byType(Card)).shape! as RoundedRectangleBorder;
    final BorderRadius radius = shape.borderRadius as BorderRadius;
    expect(radius.topLeft.x, closeTo(surface.height / 2, 0.5));
  });

  testWidgets('un nombre largo se corta con puntos y no desborda', (
    tester,
  ) async {
    const PokemonSummary fletchinder = PokemonSummary(
      id: 662,
      name: 'fletchinder',
      spriteUrl:
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/662.png',
    );
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 120,
          child: PokemonCard(summary: fletchinder, onTap: () {}),
        ),
        _colorsReturning(null),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('el sprite lleva el Hero con el tag del Pokémon', (tester) async {
    await tester.pumpWidget(
      _host(
        PokemonCard(summary: pikachu, onTap: () {}),
        _colorsReturning(null),
      ),
    );

    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'pokemon-image-25');
  });
}
