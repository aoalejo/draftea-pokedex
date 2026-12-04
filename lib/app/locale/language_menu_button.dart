import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_state.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Globo de la barra superior: menú "Español / English" con marca en el actual (D39).
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return BlocBuilder<LocaleCubit, LocaleState>(
      builder: (BuildContext context, LocaleState state) {
        final String current = state.locale.languageCode;
        return PopupMenuButton<String>(
          tooltip: l10n.languageMenuTooltip,
          icon: const Icon(Icons.language),
          onSelected: (String code) => context.read<LocaleCubit>().select(code),
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            CheckedPopupMenuItem<String>(
              value: 'es',
              checked: current == 'es',
              child: Text(l10n.languageSpanish),
            ),
            CheckedPopupMenuItem<String>(
              value: 'en',
              checked: current == 'en',
              child: Text(l10n.languageEnglish),
            ),
          ],
        );
      },
    );
  }
}
