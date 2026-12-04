import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/abilities_section.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('muestra los nombres formateados y marca solo la oculta', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const AbilitiesSection(
          abilities: <Ability>[
            Ability(name: 'static', isHidden: false),
            Ability(name: 'lightning-rod', isHidden: true),
          ],
        ),
      ),
    );

    expect(find.text('Habilidades'), findsOneWidget);
    expect(find.text('Static'), findsOneWidget);
    expect(find.text('Lightning Rod'), findsOneWidget);
    expect(find.text('Oculta'), findsOneWidget);
  });
}
