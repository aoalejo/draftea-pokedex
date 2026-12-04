import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pokedex/app/locale/language_menu_button.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_state.dart';
import 'package:pokedex/app/locale/locale_store.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_facts.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_header.dart';
import 'package:pokedex/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('en');
  });

  testWidgets('choosing English switches the labels and keeps the choice', (
    WidgetTester tester,
  ) async {
    final LocaleStore store = MemoryLocaleStore();
    final LocaleCubit cubit = LocaleCubit(
      store: store,
      systemLocale: const Locale('es'),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: cubit,
        child: BlocBuilder<LocaleCubit, LocaleState>(
          builder: (BuildContext context, LocaleState state) {
            return MaterialApp(
              theme: buildLightTheme(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: state.locale,
              home: Scaffold(
                appBar: AppBar(actions: const <Widget>[LanguageMenuButton()]),
                body: Builder(
                  builder: (BuildContext context) {
                    return Column(
                      children: <Widget>[
                        const DetailFacts(
                          heightDecimeters: 17,
                          weightHectograms: 69,
                        ),
                        Text(
                          typeLabel(
                            AppLocalizations.of(context),
                            PokemonType.fire,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Altura'), findsOneWidget);
    expect(find.text('Fuego'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Height'), findsOneWidget);
    expect(find.text('Fire'), findsOneWidget);
    expect(find.text('1.7 m'), findsOneWidget);
    expect(find.text('Altura'), findsNothing);
    expect(store.read(), 'en');
  });
}
