import 'package:flutter/material.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Valor máximo de una estadística base; la barra se llena en proporción a este.
const int maxBaseStat = 255;

/// Texto localizado de una estadística base.
String statLabel(AppLocalizations l10n, StatKind kind) => switch (kind) {
  StatKind.hp => l10n.statHp,
  StatKind.attack => l10n.statAttack,
  StatKind.defense => l10n.statDefense,
  StatKind.specialAttack => l10n.statSpecialAttack,
  StatKind.specialDefense => l10n.statSpecialDefense,
  StatKind.speed => l10n.statSpeed,
};

/// Sección "Estadísticas base": una barra de un solo color por estadística, con el valor al lado.
class StatBars extends StatelessWidget {
  const StatBars({required this.stats, required this.color, super.key});

  final List<BaseStat> stats;

  /// Color de las barras: el de la cabecera del detalle.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.sectionStats, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final BaseStat stat in stats)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  SizedBox(width: 130, child: Text(statLabel(l10n, stat.kind))),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: stat.value / maxBaseStat,
                        color: color,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${stat.value}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
