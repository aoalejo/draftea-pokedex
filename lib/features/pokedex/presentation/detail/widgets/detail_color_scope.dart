import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/type_colors.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

const double _minLuminance = 0.08;
const double _maxLuminance = 0.85;

/// Resuelve el color de la cabecera del detalle y se lo pasa a [builder] (FR-038).
///
/// Usa el mismo color que la tarjeta del listado: el de [PokemonColorCache] para
/// el sprite del mismo id. Si todavía no está calculado, si no hay caché, o si
/// es muy claro u oscuro, usa el color del tipo principal. Sin tipos (vista
/// previa), usa `primaryContainer`.
class DetailColorScope extends StatefulWidget {
  const DetailColorScope({
    required this.id,
    required this.spriteUrl,
    required this.types,
    required this.builder,
    super.key,
  });

  final int id;

  /// Sprite chico del mismo Pokémon: la misma imagen que usa el listado.
  final String spriteUrl;

  /// Tipos del Pokémon. Vacío mientras solo hay vista previa.
  final List<PokemonType> types;

  final Widget Function(BuildContext context, Color color) builder;

  @override
  State<DetailColorScope> createState() => _DetailColorScopeState();
}

class _DetailColorScopeState extends State<DetailColorScope> {
  PokemonColorCache? _cache;
  Color? _pokemonColor;

  @override
  void initState() {
    super.initState();
    _cache = _cacheOf(context);
    _requestColor();
  }

  @override
  void didUpdateWidget(DetailColorScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.spriteUrl != widget.spriteUrl) {
      _requestColor();
    }
  }

  void _requestColor() {
    final PokemonColorCache? cache = _cache;
    final int id = widget.id;
    if (cache == null) {
      _pokemonColor = null;
      return;
    }
    _pokemonColor = _usable(cache.peek(id));
    cache.colorFor(id, _spriteProvider(widget.spriteUrl)).then((Color? color) {
      if (!mounted || id != widget.id) return;
      final Color? usable = _usable(color);
      if (usable != _pokemonColor) setState(() => _pokemonColor = usable);
    });
  }

  /// El caché de la app, o `null` si el árbol no lo provee (p. ej. en tests de la página).
  static PokemonColorCache? _cacheOf(BuildContext context) {
    final bool provided =
        context
            .findAncestorWidgetOfExactType<
              RepositoryProvider<PokemonColorCache>
            >() !=
        null;
    return provided ? context.read<PokemonColorCache>() : null;
  }

  /// Descarta los colores que no sirven de fondo: muy claros o muy oscuros.
  static Color? _usable(Color? color) {
    if (color == null) return null;
    final double luminance = color.computeLuminance();
    if (luminance > _maxLuminance || luminance < _minLuminance) return null;
    return color;
  }

  /// La misma fuente que usa la tarjeta, para leer la imagen ya cargada.
  static ImageProvider _spriteProvider(String url) =>
      kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PokemonType? primary = widget.types.isEmpty
        ? null
        : widget.types.first;
    final Color? typeColor = primary == null
        ? null
        : theme.extension<PokemonTypeColors>()?.colorFor(primary.slug);

    final Color color =
        _pokemonColor ?? typeColor ?? theme.colorScheme.primaryContainer;
    return widget.builder(context, color);
  }
}
