import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/type_colors.dart';
import 'package:pokedex/core/color/dominant_color.dart';

void main() {
  const PokemonTypeColors types = PokemonTypeColors.standard;

  test('tiene los 18 tipos con sus slugs de la PokéAPI', () {
    expect(types.colors.length, 18);
    expect(types.colorFor('fire'), const Color(0xFFE62829));
    expect(types.colorFor('water'), const Color(0xFF2980EF));
    expect(types.colorFor('fairy'), const Color(0xFFEF70EF));
    expect(types.colorFor('unknown'), isNull);
  });

  test('el texto de cada tipo cumple contraste AA (4,5) con onColorFor', () {
    final List<String> failing = <String>[];
    types.colors.forEach((String slug, Color color) {
      final double ratio = contrastRatio(color, onColorFor(color));
      if (ratio < 4.5) {
        failing.add('$slug (${ratio.toStringAsFixed(2)})');
      }
    });

    expect(failing, isEmpty, reason: 'Tipos sin contraste AA: $failing');
  });

  test('lerp interpola cada color y copyWith reemplaza el mapa', () {
    const PokemonTypeColors other = PokemonTypeColors(<String, Color>{
      'fire': Color(0xFF000000),
    });

    final PokemonTypeColors halfway = types.lerp(other, 0.5);
    expect(
      halfway.colorFor('fire'),
      Color.lerp(types.colorFor('fire'), const Color(0xFF000000), 0.5),
    );
    expect(halfway.colorFor('water'), types.colorFor('water'));

    expect(types.lerp(null, 0.5), same(types));
    expect(types.copyWith(colors: other.colors).colors, other.colors);
  });
}
