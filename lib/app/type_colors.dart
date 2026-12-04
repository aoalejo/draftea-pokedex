import 'package:flutter/material.dart';

/// Color de cada tipo de Pokémon, con el slug en inglés de la PokéAPI como clave.
@immutable
class PokemonTypeColors extends ThemeExtension<PokemonTypeColors> {
  const PokemonTypeColors(this.colors);

  static const PokemonTypeColors standard = PokemonTypeColors(<String, Color>{
    'normal': Color(0xFF9FA19F),
    'fighting': Color(0xFFFF8000),
    'flying': Color(0xFF81B9EF),
    'poison': Color(0xFF9141CB),
    'ground': Color(0xFF915121),
    'rock': Color(0xFFAFA981),
    'bug': Color(0xFF91A119),
    'ghost': Color(0xFF704170),
    'steel': Color(0xFF60A1B8),
    'fire': Color(0xFFE62829),
    'water': Color(0xFF2980EF),
    'grass': Color(0xFF3FA129),
    'electric': Color(0xFFFAC000),
    'psychic': Color(0xFFEF4179),
    'ice': Color(0xFF3FD8FF),
    'dragon': Color(0xFF5060E1),
    'dark': Color(0xFF50413F),
    'fairy': Color(0xFFEF70EF),
  });

  final Map<String, Color> colors;

  /// Color del tipo [slug], o `null` si el slug no existe.
  Color? colorFor(String slug) => colors[slug];

  @override
  PokemonTypeColors copyWith({Map<String, Color>? colors}) {
    return PokemonTypeColors(colors ?? this.colors);
  }

  @override
  PokemonTypeColors lerp(ThemeExtension<PokemonTypeColors>? other, double t) {
    if (other is! PokemonTypeColors) {
      return this;
    }
    final Map<String, Color> blended = <String, Color>{};
    for (final MapEntry<String, Color> entry in colors.entries) {
      final Color? target = other.colors[entry.key];
      blended[entry.key] = target == null
          ? entry.value
          : Color.lerp(entry.value, target, t)!;
    }
    return PokemonTypeColors(blended);
  }
}
