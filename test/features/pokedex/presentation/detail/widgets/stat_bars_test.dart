import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/stat_bars.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(body: child),
);

const List<BaseStat> _pikachuStats = <BaseStat>[
  BaseStat(kind: StatKind.hp, value: 35),
  BaseStat(kind: StatKind.attack, value: 55),
  BaseStat(kind: StatKind.defense, value: 40),
  BaseStat(kind: StatKind.specialAttack, value: 50),
  BaseStat(kind: StatKind.specialDefense, value: 50),
  BaseStat(kind: StatKind.speed, value: 90),
];

void main() {
  testWidgets('muestra las seis estadísticas con su valor', (tester) async {
    await tester.pumpWidget(
      _host(const StatBars(stats: _pikachuStats, color: Colors.amber)),
    );

    expect(find.text('Estadísticas'), findsOneWidget);
    for (final String label in <String>[
      'PS',
      'Ataque',
      'Defensa',
      'Ataque Especial',
      'Defensa Especial',
      'Velocidad',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('90'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(6));
  });

  testWidgets('la barra se llena en proporción a 255 y del color recibido', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const StatBars(
          stats: <BaseStat>[BaseStat(kind: StatKind.speed, value: 255)],
          color: Colors.indigo,
        ),
      ),
    );

    final LinearProgressIndicator bar = tester.widget(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, 1);
    expect(bar.color, Colors.indigo);
  });

  testWidgets('un valor de 35 llena 35/255 de la barra', (tester) async {
    await tester.pumpWidget(
      _host(
        const StatBars(
          stats: <BaseStat>[BaseStat(kind: StatKind.hp, value: 35)],
          color: Colors.amber,
        ),
      ),
    );

    final LinearProgressIndicator bar = tester.widget(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(35 / 255, 1e-9));
  });
}
