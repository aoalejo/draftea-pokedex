import 'package:flutter/material.dart';
import 'package:pokedex/app/type_colors.dart';

const Color _seedColor = Color(0xFFE21C25);
const Color _lightSurface = Color(0xFFFCFCFC);
const Color _darkSurface = Color(0xFF1E1E1E);

/// Tema claro: esquema `fidelity` con semilla roja y superficies neutras.
ThemeData buildLightTheme() => _buildTheme(Brightness.light, _lightSurface);

/// Tema oscuro: esquema `fidelity` con superficies grafito.
ThemeData buildDarkTheme() => _buildTheme(Brightness.dark, _darkSurface);

ThemeData _buildTheme(Brightness brightness, Color surface) {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: _seedColor,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    brightness: brightness,
  ).copyWith(surface: surface);

  return ThemeData(
    useMaterial3: true,
    // D20: Roboto embebida en todas las plataformas. Sin esto, en web sobre
    // macOS o iOS el tema pide las fuentes del sistema de Apple, que CanvasKit
    // no tiene, y el motor baja Noto Sans Symbols de fonts.gstatic.com para
    // letras como la "é" (rompe la CSP y la recarga sin red).
    fontFamily: 'Roboto',
    colorScheme: scheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: _seedColor,
      foregroundColor: Colors.white,
    ),
    extensions: const <ThemeExtension<dynamic>>[PokemonTypeColors.standard],
  );
}
