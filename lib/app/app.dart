import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_state.dart';
import 'package:pokedex/app/pokemon_color_cache.dart';
import 'package:pokedex/app/router.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// App raíz: router, temas claro y oscuro según el sistema, e idioma elegido (D39).
class PokedexApp extends StatefulWidget {
  const PokedexApp({super.key});

  @override
  State<PokedexApp> createState() => _PokedexAppState();
}

class _PokedexAppState extends State<PokedexApp> {
  final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<PokemonColorCache>(
      create: (_) => PokemonColorCache(),
      child: BlocBuilder<LocaleCubit, LocaleState>(
        builder: (BuildContext context, LocaleState localeState) {
          return MaterialApp.router(
            onGenerateTitle: (BuildContext context) =>
                AppLocalizations.of(context).appTitle,
            routerConfig: _router,
            theme: buildLightTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: ThemeMode.system,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: localeState.locale,
          );
        },
      ),
    );
  }
}
