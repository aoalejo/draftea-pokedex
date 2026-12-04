import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_store.dart';

/// Cubit de idioma que arranca en español y no guarda nada en disco (D39).
LocaleCubit spanishLocaleCubit() =>
    LocaleCubit(store: MemoryLocaleStore(), systemLocale: const Locale('es'));

/// Provee el [LocaleCubit] en español a [child]: para `home:` y similares.
Widget withSpanishLocale(Widget child) =>
    BlocProvider<LocaleCubit>.value(value: spanishLocaleCubit(), child: child);

/// Para `MaterialApp(builder: ...)`: un solo cubit por app de prueba.
TransitionBuilder spanishLocaleBuilder() {
  final LocaleCubit cubit = spanishLocaleCubit();
  return (BuildContext context, Widget? child) =>
      BlocProvider<LocaleCubit>.value(value: cubit, child: child!);
}
