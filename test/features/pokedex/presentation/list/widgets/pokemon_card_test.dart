import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(
    body: Center(child: SizedBox(width: 180, child: child)),
  ),
);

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
    await tester.pumpWidget(_host(PokemonCard(summary: pikachu, onTap: () {})));

    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('#025'), findsOneWidget);
  });

  testWidgets('expone la etiqueta semántica "Nombre, número n"', (
    tester,
  ) async {
    await tester.pumpWidget(_host(PokemonCard(summary: pikachu, onTap: () {})));

    expect(find.bySemanticsLabel('Pikachu, número 25'), findsOneWidget);
  });

  testWidgets('al tocar la tarjeta llama a onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(PokemonCard(summary: pikachu, onTap: () => taps++)),
    );

    await tester.tap(find.byType(InkWell));

    expect(taps, 1);
  });

  testWidgets('sin tinte, la tarjeta usa el color neutro del tema', (
    tester,
  ) async {
    await tester.pumpWidget(_host(PokemonCard(summary: pikachu, onTap: () {})));

    expect(tester.widget<Card>(find.byType(Card)).color, isNull);
  });
}
