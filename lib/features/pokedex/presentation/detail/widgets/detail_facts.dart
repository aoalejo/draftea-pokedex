import 'package:flutter/material.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Sección "Datos": altura y peso, en decímetros y hectogramos como los entrega la API.
class DetailFacts extends StatelessWidget {
  const DetailFacts({
    required this.heightDecimeters,
    required this.weightHectograms,
    super.key,
  });

  final int heightDecimeters;
  final int weightHectograms;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.sectionData,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _Fact(
                  label: l10n.height,
                  value: formatHeight(heightDecimeters, l10n.localeName),
                ),
              ),
              Expanded(
                child: _Fact(
                  label: l10n.weight,
                  value: formatWeight(weightHectograms, l10n.localeName),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: theme.textTheme.titleLarge),
      ],
    );
  }
}
