import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/pokemon_image.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Tarjeta de un Pokémon en el listado: sprite en un círculo, nombre y número de fondo.
///
/// Pide a [PokemonColorCache] el color de su miniatura al construirse y tiñe el
/// fondo con un 10 % de ese color (FR-037). Sin color, queda neutra.
class PokemonCard extends StatefulWidget {
  const PokemonCard({required this.summary, required this.onTap, super.key});

  final PokemonSummary summary;
  final VoidCallback onTap;

  @override
  State<PokemonCard> createState() => _PokemonCardState();
}

class _PokemonCardState extends State<PokemonCard> {
  late final PokemonColorCache _colors;
  Color? _tint;
  bool _hovered = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _colors = context.read<PokemonColorCache>();
    _requestTint();
  }

  @override
  void didUpdateWidget(PokemonCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.summary.id != widget.summary.id ||
        oldWidget.summary.spriteUrl != widget.summary.spriteUrl) {
      _requestTint();
    }
  }

  void _requestTint() {
    final int id = widget.summary.id;
    _tint = _colors.peek(id);
    _colors.colorFor(id, _spriteProvider(widget.summary.spriteUrl)).then((
      Color? color,
    ) {
      if (!mounted || id != widget.summary.id || color == _tint) return;
      setState(() => _tint = color);
    });
  }

  /// La misma fuente que muestra [PokemonImage], para leer la imagen ya cargada.
  static ImageProvider _spriteProvider(String url) =>
      kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String name = displayName(widget.summary.name);
    final Color? tint = _tint;
    // D37: el número de fondo y el borde del círculo usan el mismo color, calculado una vez.
    final Color numberColor = scheme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.5)
        : Colors.black.withValues(alpha: 0.1);

    // Sin `focusable` la tarjeta no es un nodo enfocable en el árbol de semántica:
    // en web el Tab del navegador la salta (V15). `onTap` lo expone como acción,
    // así Enter sobre el nodo la abre igual que el toque.
    return Semantics(
      button: true,
      focusable: true,
      focused: _focused,
      onTap: widget.onTap,
      label: l10n.pokemonSemanticLabel(name, widget.summary.id.toString()),
      excludeSemantics: true,
      child: Card(
        // En reposo igual que antes (elevación 2, sin borde); el hover y el foco
        // solo suman elevación y un borde visible.
        elevation: _hovered ? 6 : 2,
        color: tint == null
            ? null
            : Color.alphaBlend(tint.withValues(alpha: 0.1), scheme.surface),
        shape: _focused
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: scheme.primary, width: 2),
              )
            : null,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: widget.onTap,
          onHover: (bool hovered) => setState(() => _hovered = hovered),
          onFocusChange: (bool focused) => setState(() => _focused = focused),
          child: Stack(
            children: <Widget>[
              Positioned(
                right: 8,
                top: -6,
                child: Text(
                  formatNumber(widget.summary.id),
                  style: rubik(
                    TextStyle(fontSize: 64, color: numberColor),
                    weight: 700,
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
                      // Que nada de adentro se salga del círculo.
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: numberColor, width: 3),
                      ),
                      child: Hero(
                        tag: 'pokemon-image-${widget.summary.id}',
                        child: PokemonImage(
                          url: widget.summary.spriteUrl,
                          size: 76,
                          semanticLabel: name,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: rubik(
                        Theme.of(context).textTheme.titleSmall ??
                            const TextStyle(),
                        weight: 700,
                      ),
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
