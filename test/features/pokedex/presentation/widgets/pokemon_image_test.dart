import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/pokemon_image.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  const String url = 'https://example.invalid/sprites/25.png';

  testWidgets('muestra el reemplazo de carga mientras la imagen llega', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonImage(
          url: url,
          size: 96,
          semanticLabel: 'Pikachu, número 25',
          placeholderBuilder: (_) => const Text('CARGANDO'),
          errorBuilder: (_) => const Text('ERROR'),
        ),
      ),
    );

    expect(find.text('CARGANDO'), findsOneWidget);
  });

  testWidgets('muestra el reemplazo de error si la carga falla', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PokemonImage(
          url: url,
          size: 96,
          semanticLabel: 'Pikachu, número 25',
          placeholderBuilder: (_) => const Text('CARGANDO'),
          errorBuilder: (_) => const Text('ERROR'),
          // Image.network falla de verdad en flutter test (HTTP 400).
          useWebImage: true,
        ),
      ),
    );

    for (var i = 0; i < 50 && find.text('ERROR').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    expect(find.text('ERROR'), findsOneWidget);
    expect(find.text('CARGANDO'), findsNothing);
  });

  testWidgets('expone la etiqueta semántica y ocupa el tamaño pedido', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const PokemonImage(
          url: url,
          size: 72,
          semanticLabel: 'Pikachu, número 25',
        ),
      ),
    );

    expect(find.bySemanticsLabel('Pikachu, número 25'), findsOneWidget);
    expect(tester.getSize(find.byType(PokemonImage)), const Size(72, 72));
  });
}
