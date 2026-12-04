import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/locale/locale_state.dart';
import 'package:pokedex/app/locale/locale_store.dart';

/// Idiomas que tiene la app (D39). El resto cae en español.
const List<String> supportedLanguageCodes = <String>['es', 'en'];

/// Elige el idioma: el guardado; si no hay, el del sistema si es español o
/// inglés; si no, español. La elección se guarda al cambiarla.
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit({required LocaleStore store, required Locale systemLocale})
    : _store = store,
      super(
        LocaleState(_initialLocale(store.read(), systemLocale.languageCode)),
      );

  final LocaleStore _store;

  static Locale _initialLocale(String? saved, String systemCode) {
    if (saved != null && supportedLanguageCodes.contains(saved)) {
      return Locale(saved);
    }
    if (supportedLanguageCodes.contains(systemCode)) return Locale(systemCode);
    return const Locale('es');
  }

  /// Cambia el idioma y lo recuerda. Elegir el que ya está no hace nada.
  void select(String languageCode) {
    if (!supportedLanguageCodes.contains(languageCode)) return;
    if (languageCode == state.locale.languageCode) return;
    emit(LocaleState(Locale(languageCode)));
    unawaited(_store.write(languageCode));
  }
}
