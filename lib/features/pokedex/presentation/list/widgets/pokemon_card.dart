import 'package:flutter/material.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/pokemon_image.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Tarjeta de un Pokémon en el listado: sprite en un círculo, nombre y número de fondo.
///
/// [tint] tiñe el fondo con un 10 % del color; por ahora queda en `null` (neutra).
class PokemonCard extends StatelessWidget {
  const PokemonCard({
    required this.summary,
    required this.onTap,
    this.tint,
    super.key,
  });

  final PokemonSummary summary;
  final VoidCallback onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String name = displayName(summary.name);

    return Semantics(
      button: true,
      label: l10n.pokemonSemanticLabel(name, summary.id.toString()),
      excludeSemantics: true,
      child: Card(
        elevation: 2,
        color: tint == null
            ? null
            : Color.alphaBlend(tint!.withValues(alpha: 0.1), scheme.surface),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              Positioned(
                right: 8,
                top: -6,
                child: Text(
                  formatNumber(summary.id),
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 88,
                      height: 88,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.primary, width: 3),
                      ),
                      child: PokemonImage(
                        url: summary.spriteUrl,
                        size: 76,
                        semanticLabel: name,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
