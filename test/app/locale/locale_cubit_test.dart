import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_state.dart';
import 'package:pokedex/app/locale/locale_store.dart';

void main() {
  group('initial locale', () {
    LocaleCubit build({String? saved, required Locale system}) => LocaleCubit(
      store: MemoryLocaleStore(saved: saved),
      systemLocale: system,
    );

    test('follows the system when it is Spanish or English', () {
      expect(
        build(system: const Locale('en')).state,
        const LocaleState(Locale('en')),
      );
      expect(
        build(system: const Locale('es', 'AR')).state,
        const LocaleState(Locale('es')),
      );
    });

    test('falls back to Spanish for any other system language', () {
      expect(
        build(system: const Locale('fr')).state,
        const LocaleState(Locale('es')),
      );
    });

    test('uses the saved choice over the system language', () {
      expect(
        build(saved: 'en', system: const Locale('es')).state,
        const LocaleState(Locale('en')),
      );
    });

    test('ignores a saved value that is not a supported language', () {
      expect(
        build(saved: 'fr', system: const Locale('en')).state,
        const LocaleState(Locale('en')),
      );
    });
  });

  group('select', () {
    blocTest<LocaleCubit, LocaleState>(
      'emits English and saves it',
      build: () => LocaleCubit(
        store: MemoryLocaleStore(),
        systemLocale: const Locale('es'),
      ),
      act: (LocaleCubit cubit) => cubit.select('en'),
      expect: () => <LocaleState>[const LocaleState(Locale('en'))],
      verify: (LocaleCubit cubit) {
        expect(cubit.state.locale.languageCode, 'en');
      },
    );

    blocTest<LocaleCubit, LocaleState>(
      'does nothing when the language is already the current one',
      build: () => LocaleCubit(
        store: MemoryLocaleStore(),
        systemLocale: const Locale('es'),
      ),
      act: (LocaleCubit cubit) => cubit.select('es'),
      expect: () => <LocaleState>[],
    );

    blocTest<LocaleCubit, LocaleState>(
      'ignores unsupported languages',
      build: () => LocaleCubit(
        store: MemoryLocaleStore(),
        systemLocale: const Locale('es'),
      ),
      act: (LocaleCubit cubit) => cubit.select('fr'),
      expect: () => <LocaleState>[],
    );

    test('saves the choice so the next start keeps it', () async {
      final MemoryLocaleStore store = MemoryLocaleStore();
      final LocaleCubit cubit = LocaleCubit(
        store: store,
        systemLocale: const Locale('es'),
      );

      cubit.select('en');
      await Future<void>.delayed(Duration.zero);

      expect(store.read(), 'en');
      await cubit.close();
    });
  });
}
