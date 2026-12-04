import 'package:flutter/material.dart';
import 'package:pokedex/app/type_colors.dart';
import 'package:pokedex/core/color/dominant_color.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/pokemon_image.dart';
import 'package:pokedex/l10n/app_localizations.dart';

const double _artworkSize = 200;
const double _previewArtworkSize = 120;

/// Texto localizado de un tipo de Pokémon.
String typeLabel(AppLocalizations l10n, PokemonType type) => switch (type) {
  PokemonType.normal => l10n.typeNormal,
  PokemonType.fire => l10n.typeFire,
  PokemonType.water => l10n.typeWater,
  PokemonType.electric => l10n.typeElectric,
  PokemonType.grass => l10n.typeGrass,
  PokemonType.ice => l10n.typeIce,
  PokemonType.fighting => l10n.typeFighting,
  PokemonType.poison => l10n.typePoison,
  PokemonType.ground => l10n.typeGround,
  PokemonType.flying => l10n.typeFlying,
  PokemonType.psychic => l10n.typePsychic,
  PokemonType.bug => l10n.typeBug,
  PokemonType.rock => l10n.typeRock,
  PokemonType.ghost => l10n.typeGhost,
  PokemonType.dragon => l10n.typeDragon,
  PokemonType.dark => l10n.typeDark,
  PokemonType.steel => l10n.typeSteel,
  PokemonType.fairy => l10n.typeFairy,
  PokemonType.unknown => l10n.typeUnknown,
};

/// Cabecera teñida del detalle: imagen grande, número, nombre y tipos en píldoras.
///
/// Con [DetailHeader.fromPreview] (llegada desde el listado, mientras carga el
/// detalle) no hay tipos todavía, y la imagen es el sprite que ya está en pantalla.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    required this.id,
    required this.name,
    required this.types,
    required this.imageUrl,
    required this.imageSize,
    required this.color,
    super.key,
  });

  /// Cabecera con los datos completos: artwork grande y tipos.
  factory DetailHeader.fromDetail(
    PokemonDetail detail, {
    required Color color,
  }) {
    return DetailHeader(
      id: detail.id,
      name: detail.name,
      types: detail.types,
      imageUrl: detail.artworkUrl,
      imageSize: _artworkSize,
      color: color,
    );
  }

  /// Cabecera mientras carga el detalle: sin tipos, con el sprite del listado.
  factory DetailHeader.fromPreview(
    PokemonSummary preview, {
    required Color color,
  }) {
    return DetailHeader(
      id: preview.id,
      name: preview.name,
      types: const <PokemonType>[],
      imageUrl: preview.spriteUrl,
      imageSize: _previewArtworkSize,
      color: color,
    );
  }

  final int id;
  final String name;
  final List<PokemonType> types;
  final String imageUrl;
  final double imageSize;

  /// Color de fondo de la cabecera. El texto va blanco o negro según el contraste.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Color foreground = onColorFor(color);
    final String displayed = displayName(name);

    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Column(
          children: <Widget>[
            PokemonImage(
              url: imageUrl,
              size: imageSize,
              semanticLabel: displayed,
            ),
            const SizedBox(height: 12),
            Text(
              formatNumber(id),
              style: TextStyle(
                color: foreground.withValues(alpha: 0.8),
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              displayed,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (types.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final PokemonType type in types)
                    _TypePill(type: type, label: typeLabel(l10n, type)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Píldora de un tipo, del color del tipo y con el texto por contraste.
class _TypePill extends StatelessWidget {
  const _TypePill({required this.type, required this.label});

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
