import 'package:flutter/material.dart';
import 'package:pokedex/core/format/pokemon_format.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Sección "Habilidades". La habilidad oculta lleva una marca al lado.
class AbilitiesSection extends StatelessWidget {
  const AbilitiesSection({required this.abilities, super.key});

  final List<Ability> abilities;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.sectionAbilities, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final Ability ability in abilities)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(displayName(ability.name))),
                  if (ability.isHidden)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        child: Text(
                          l10n.hiddenAbility,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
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
