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

/// Alto de la celda cuando no hay altura acotada (p. ej. en tests). La tarjeta
/// en sí mide esto menos el margen de [_cardMargin].
const double _fallbackHeight = 120;

/// Margen del `Card` (el de Material 3 por defecto). Se fija explícito para
/// poder descontarlo del alto: sin eso, la forma se calcula con la altura de la
/// celda y el círculo queda corrido 4 px respecto del semicírculo.
const EdgeInsets _cardMargin = EdgeInsets.all(4);

/// Radio de las esquinas derechas (D44).
const double _rightRadius = 12;

/// Tarjeta horizontal de un Pokémon en el listado (D44): a la izquierda, un
/// semicírculo del alto de la tarjeta (celda menos el margen) con el sprite en un círculo blanco
/// concéntrico; a la derecha, el número de fondo y el nombre, alineados a la
/// derecha. Pide a [PokemonColorCache] el color de su miniatura al construirse
/// y tiñe el fondo con un 10 % de ese color (FR-037). Sin color, queda neutra.
class PokemonCard extends StatefulWidget {
  const PokemonCard({required this.summary, required this.onTap, super.key});

  final PokemonSummary summary;
  final VoidCallback onTap;

  @override
  State<PokemonCard> createState() => _PokemonCardState();
}

/// Forma de la tarjeta: las esquinas izquierdas son la mitad del alto propio
/// de la tarjeta (un semicírculo) y las derechas, 12 px. El borde de foco solo aparece con [focused].
ShapeBorder _cardShape(
  double height, {
  required bool focused,
  required ColorScheme scheme,
}) {
  final Radius left = Radius.circular(height / 2);
  const Radius right = Radius.circular(_rightRadius);
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: left,
      bottomLeft: left,
      topRight: right,
      bottomRight: right,
    ),
    side: focused
        ? BorderSide(color: scheme.primary, width: 2)
        : BorderSide.none,
  );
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
    final TextStyle nameStyle =
        (Theme.of(context).textTheme.titleMedium ?? const TextStyle()).copyWith(
          fontSize: 18,
          // Interlineado 1: número y nombre entran en el alto de la tarjeta.
          height: 1,
        );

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
      // La forma depende del alto real, así que se mide con LayoutBuilder.
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Alto de la tarjeta: la celda menos el margen del Card.
          final double height =
              constraints.constrainHeight(_fallbackHeight) -
              _cardMargin.vertical;
          final ShapeBorder shape = _cardShape(
            height,
            focused: _focused,
            scheme: scheme,
          );
          return Card(
            // En reposo igual que antes (elevación 2, sin borde); el hover y el foco
            // solo suman elevación y un borde visible.
            margin: _cardMargin,
            elevation: _hovered ? 6 : 2,
            color: tint == null
                ? null
                : Color.alphaBlend(tint.withValues(alpha: 0.1), scheme.surface),
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: shape,
              mouseCursor: SystemMouseCursors.click,
              onTap: widget.onTap,
              onHover: (bool hovered) => setState(() => _hovered = hovered),
              onFocusChange: (bool focused) =>
                  setState(() => _focused = focused),
              child: SizedBox(
                height: height,
                child: Stack(
                  children: <Widget>[
                    // Círculo blanco con el sprite, centrado en el semicírculo izquierdo.
                    Positioned(
                      left: height / 2 - 44,
                      top: (height - 88) / 2,
                      child: Container(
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
                    ),
                    // Número y nombre, a la derecha de la zona redonda, centrados en vertical.
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: height,
                          end: 16,
                        ),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              // Si la tarjeta es angosta o el número es largo, se achica en vez de pisar el círculo.
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  formatNumber(widget.summary.id),
                                  style: rubik(
                                    TextStyle(
                                      fontSize: 64,
                                      height: 1,
                                      color: numberColor,
                                    ),
                                    weight: 700,
                                  ),
                                ),
                              ),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: rubik(nameStyle, weight: 700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
