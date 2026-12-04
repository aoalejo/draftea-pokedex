import 'package:flutter/material.dart';
import 'package:pokedex/app/type_colors.dart';
import 'package:pokedex/core/color/dominant_color.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

/// Píldora de un tipo: fondo del color del tipo y texto blanco o negro por contraste (FR-039).
class TypePill extends StatelessWidget {
  const TypePill({required this.type, required this.label, super.key});

  final PokemonType type;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color background =
        theme.extension<PokemonTypeColors>()?.colorFor(type.slug) ??
        theme.colorScheme.surfaceContainerHighest;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            color: onColorFor(background),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
