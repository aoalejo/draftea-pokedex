import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_header.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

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
  testWidgets('muestra número, nombre y tipo en español', (tester) async {
    await tester.pumpWidget(
      _host(DetailHeader.fromDetail(_pikachu, color: Colors.amber)),
    );

    expect(find.text('#025'), findsOneWidget);
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('Eléctrico'), findsOneWidget);
  });

  testWidgets('tiñe el fondo con el color recibido', (tester) async {
    await tester.pumpWidget(
      _host(DetailHeader.fromDetail(_pikachu, color: Colors.teal)),
    );

    final ColoredBox background = tester.widget<ColoredBox>(
      find
          .ancestor(of: find.text('Pikachu'), matching: find.byType(ColoredBox))
          .first,
    );
    expect(background.color, Colors.teal);
  });

  testWidgets('desde la vista previa muestra nombre y número, sin tipos', (
    tester,
  ) async {
    const preview = PokemonSummary(
      id: 4,
      name: 'mr-mime',
      spriteUrl: 'https://example.invalid/4.png',
    );

    await tester.pumpWidget(
      _host(DetailHeader.fromPreview(preview, color: Colors.red)),
    );

    expect(find.text('#004'), findsOneWidget);
    expect(find.text('Mr Mime'), findsOneWidget);
    expect(find.text('Eléctrico'), findsNothing);
  });

  testWidgets('la imagen comparte el Hero con el tag del Pokémon', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(DetailHeader.fromDetail(_pikachu, color: Colors.amber)),
    );

    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'pokemon-image-25');
  });

  testWidgets(
    'el número queda a la misma altura con vista previa y con datos',
    (tester) async {
      const preview = PokemonSummary(
        id: 25,
        name: 'pikachu',
        spriteUrl: 'https://example.invalid/25.png',
      );

      await tester.pumpWidget(
        _host(DetailHeader.fromPreview(preview, color: Colors.amber)),
      );
      final double previewTop = tester.getTopLeft(find.text('#025')).dy;

      await tester.pumpWidget(
        _host(DetailHeader.fromDetail(_pikachu, color: Colors.amber)),
      );
      final double detailTop = tester.getTopLeft(find.text('#025')).dy;

      expect(detailTop, previewTop);
    },
  );
}
