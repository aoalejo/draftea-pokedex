import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/stat_bars.dart';
import 'package:pokedex/l10n/app_localizations.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: child,
    ),
  ),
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
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();

    final LinearProgressIndicator bar = tester.widget(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(35 / 255, 1e-9));
  });

  group('animación', () {
    List<double> bars(WidgetTester tester) => <double>[
      for (final LinearProgressIndicator bar
          in tester.widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          ))
        bar.value ?? 0,
    ];

    testWidgets('las barras arrancan vacías', (tester) async {
      await tester.pumpWidget(
        _host(const StatBars(stats: _pikachuStats, color: Colors.amber)),
      );

      expect(bars(tester), everyElement(0));
    });

    testWidgets('a los 600 ms la primera está llena y la última no', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const StatBars(stats: _pikachuStats, color: Colors.amber)),
      );

      await tester.pump(const Duration(milliseconds: 600));

      expect(bars(tester).first, closeTo(35 / 255, 1e-9));
      expect(bars(tester).last, lessThan(90 / 255));
    });

    testWidgets('al terminar, todas quedan en su valor', (tester) async {
      await tester.pumpWidget(
        _host(const StatBars(stats: _pikachuStats, color: Colors.amber)),
      );

      await tester.pumpAndSettle();

      expect(bars(tester), <double>[
        35 / 255,
        55 / 255,
        40 / 255,
        50 / 255,
        50 / 255,
        90 / 255,
      ]);
    });

    testWidgets('con reducir movimiento aparecen llenas, sin animar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const StatBars(stats: _pikachuStats, color: Colors.amber),
          reduceMotion: true,
        ),
      );

      expect(bars(tester), <double>[
        35 / 255,
        55 / 255,
        40 / 255,
        50 / 255,
        50 / 255,
        90 / 255,
      ]);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
