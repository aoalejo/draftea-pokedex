import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/type_pill.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/type_pills_loader.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Center(child: child),
    ),
  ),
);

List<String> _labels(WidgetTester tester) => <String>[
  for (final TypePill pill in tester.widgetList<TypePill>(
    find.byType(TypePill),
  ))
    pill.label,
];

void main() {
  test(
    'pickPokemonTypes devuelve tres tipos distintos, sin el desconocido',
    () {
      for (var seed = 0; seed < 50; seed++) {
        final List<PokemonType> types = pickPokemonTypes(math.Random(seed));

        expect(types, hasLength(3));
        expect(types.toSet(), hasLength(3));
        expect(types, isNot(contains(PokemonType.unknown)));
      }
    },
  );

  testWidgets(
    'muestra tres píldoras con tipos distintos y etiqueta en español',
    (tester) async {
      await tester.pumpWidget(_host(TypePillsLoader(random: math.Random(7))));

      final List<String> labels = _labels(tester);
      expect(labels, hasLength(3));
      expect(labels.toSet(), hasLength(3));
      expect(labels, isNot(contains('Desconocido')));
    },
  );

  testWidgets('con el mismo Random, los mismos tipos', (tester) async {
    await tester.pumpWidget(_host(TypePillsLoader(random: math.Random(7))));
    final List<String> first = _labels(tester);

    await tester.pumpWidget(_host(TypePillsLoader(random: math.Random(7))));

    expect(_labels(tester), first);
  });

  testWidgets('las píldoras rebotan en secuencia mientras anima', (
    tester,
  ) async {
    await tester.pumpWidget(_host(TypePillsLoader(random: math.Random(7))));

    await tester.pump(const Duration(milliseconds: 100));

    final List<double> lifts = <double>[
      for (final Transform transform in tester.widgetList<Transform>(
        find.descendant(
          of: find.byType(TypePillsLoader),
          matching: find.byType(Transform),
        ),
      ))
        transform.transform.getTranslation().y,
    ];
    expect(lifts, hasLength(3));
    expect(lifts.any((double dy) => dy < 0), isTrue);
    expect(lifts.any((double dy) => dy == 0), isTrue);
  });

  testWidgets('con reducir movimiento quedan quietas, sin animar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(TypePillsLoader(random: math.Random(7)), reduceMotion: true),
    );

    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.hasRunningAnimations, isFalse);
    for (final Transform transform in tester.widgetList<Transform>(
      find.descendant(
        of: find.byType(TypePillsLoader),
        matching: find.byType(Transform),
      ),
    )) {
      expect(transform.transform.getTranslation().y, 0);
    }
  });

  testWidgets('el lector de pantalla anuncia "cargando más"', (tester) async {
    await tester.pumpWidget(_host(TypePillsLoader(random: math.Random(7))));

    expect(find.bySemanticsLabel('Cargando más Pokémon'), findsOneWidget);
  });
}
