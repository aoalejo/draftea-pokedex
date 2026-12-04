import 'package:flutter/material.dart';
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
}
