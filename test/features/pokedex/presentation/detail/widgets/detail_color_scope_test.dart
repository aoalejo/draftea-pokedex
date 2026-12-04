import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_color_scope.dart';
import 'package:pokedex/l10n/app_localizations.dart';

const String _sprite = 'https://example.invalid/25-sprite.png';

/// Color de tipo eléctrico en la paleta (FAC000) y de fuego (E62829).
const Color _electric = Color(0xFFFAC000);
const Color _fire = Color(0xFFE62829);

/// Monta el scope con un caché de color fijo (o sin caché si [resolved] es null)
/// y devuelve, en [seen], el color que recibió el builder.
Future<Color?> _pump(
  WidgetTester tester, {
  required List<PokemonType> types,
  bool withCache = true,
  Color? resolved,
}) async {
  Color? seen;
  final Widget scope = DetailColorScope(
    id: 25,
    spriteUrl: _sprite,
    types: types,
    builder: (BuildContext context, Color color) {
      seen = color;
      return const SizedBox();
    },
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: withCache
          ? RepositoryProvider<PokemonColorCache>(
              create: (_) => PokemonColorCache(resolver: (_) async => resolved),
              child: scope,
            )
          : scope,
    ),
  );
  await tester.pumpAndSettle();
  return seen;
}

void main() {
  testWidgets('usa el color de la tarjeta cuando es válido', (tester) async {
    const Color pokemon = Color(0xFF2E7D32);

    final Color? seen = await _pump(
      tester,
      types: const <PokemonType>[PokemonType.electric],
      resolved: pokemon,
    );

    expect(seen, pokemon);
  });

  testWidgets('sin color calculado, usa el del tipo principal', (tester) async {
    final Color? seen = await _pump(
      tester,
      types: const <PokemonType>[PokemonType.electric],
      resolved: null,
    );

    expect(seen, _electric);
  });

  testWidgets('si el color es demasiado claro, usa el del tipo principal', (
    tester,
  ) async {
    final Color? seen = await _pump(
      tester,
      types: const <PokemonType>[PokemonType.electric],
      resolved: const Color(0xFFF5F5F5),
    );

    expect(seen, _electric);
  });

  testWidgets('si el color es demasiado oscuro, usa el del tipo principal', (
    tester,
  ) async {
    final Color? seen = await _pump(
      tester,
      types: const <PokemonType>[PokemonType.fire],
      resolved: const Color(0xFF0A0A0A),
    );

    expect(seen, _fire);
  });

  testWidgets('sin caché en el árbol, usa el del tipo principal', (
    tester,
  ) async {
    final Color? seen = await _pump(
      tester,
      types: const <PokemonType>[PokemonType.electric],
      withCache: false,
    );

    expect(seen, _electric);
  });

  testWidgets(
    'desde la vista previa, sin tipos ni color, usa primaryContainer',
    (tester) async {
      final Color? seen = await _pump(
        tester,
        types: const <PokemonType>[],
        resolved: null,
      );

      expect(seen, buildLightTheme().colorScheme.primaryContainer);
    },
  );
}
