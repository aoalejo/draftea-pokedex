import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_facts.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('muestra altura y peso formateados en español', (tester) async {
    await tester.pumpWidget(
      _host(const DetailFacts(heightDecimeters: 4, weightHectograms: 60)),
    );

    expect(find.text('Datos'), findsOneWidget);
    expect(find.text('Altura'), findsOneWidget);
    expect(find.text('0,4 m'), findsOneWidget);
    expect(find.text('Peso'), findsOneWidget);
    expect(find.text('6,0 kg'), findsOneWidget);
  });
}
