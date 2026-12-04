import 'package:flutter/material.dart';
import 'package:pokedex/app/type_colors.dart';

const Color _seedColor = Color(0xFFE21C25);
const Color _lightSurface = Color(0xFFFCFCFC);
const Color _darkSurface = Color(0xFF1E1E1E);

/// Tema claro: esquema `fidelity` con semilla roja y superficies neutras.
ThemeData buildLightTheme() => _buildTheme(Brightness.light, _lightSurface);

/// Tema oscuro: esquema `fidelity` con superficies grafito.
ThemeData buildDarkTheme() => _buildTheme(Brightness.dark, _darkSurface);

/// Estilo Rubik (D41) para títulos y números, con el peso fijado en el eje `wght`
/// de la fuente variable. El resto de la interfaz sigue en Roboto.
TextStyle rubik(TextStyle base, {required double weight}) => base.copyWith(
  fontFamily: 'Rubik',
  fontWeight: FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
  fontVariations: <FontVariation>[FontVariation('wght', weight)],
);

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
    appBarTheme: AppBarTheme(
      backgroundColor: _seedColor,
      foregroundColor: Colors.white,
      titleTextStyle: rubik(
        const TextStyle(fontSize: 22, color: Colors.white),
        weight: 500,
      ),
    ),
    extensions: const <ThemeExtension<dynamic>>[PokemonTypeColors.standard],
  );
}
