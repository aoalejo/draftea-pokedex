import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/app/type_colors.dart';

void main() {
  group('buildLightTheme', () {
    final ThemeData theme = buildLightTheme();

    test('usa el esquema claro con superficie casi blanca', () {
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.colorScheme.surface, const Color(0xFFFCFCFC));
    });

    test('la barra superior es roja con texto blanco', () {
      expect(theme.appBarTheme.backgroundColor, const Color(0xFFE21C25));
      expect(theme.appBarTheme.foregroundColor, Colors.white);
    });

    test('expone los colores de tipo', () {
      expect(theme.extension<PokemonTypeColors>(), PokemonTypeColors.standard);
    });
  });

  group('buildDarkTheme', () {
    final ThemeData theme = buildDarkTheme();

    test('usa el esquema oscuro con superficie grafito', () {
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.surface, const Color(0xFF1E1E1E));
    });

    test('la barra superior es roja con texto blanco', () {
      expect(theme.appBarTheme.backgroundColor, const Color(0xFFE21C25));
      expect(theme.appBarTheme.foregroundColor, Colors.white);
    });

    test('expone los colores de tipo', () {
      expect(theme.extension<PokemonTypeColors>(), PokemonTypeColors.standard);
    });
  });
}
