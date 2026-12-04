import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/l10n/app_localizations.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('es'));

Future<void> _pump(
  WidgetTester tester, {
  required ConnectivityState state,
  String? age,
  VoidCallback? onUpdate,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Scaffold(
        body: ConnectionBanner(
          state: state,
          age: age,
          onUpdate: onUpdate ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('con red no muestra nada', (tester) async {
    await _pump(tester, state: const ConnectivityOnline(), age: 'hace 1 hora');

    expect(find.text(_l10n.offlineBanner('hace 1 hora')), findsNothing);
    expect(find.text(_l10n.connectionRestored), findsNothing);
    expect(find.text(_l10n.update), findsNothing);
  });

  testWidgets('sin red muestra la antigüedad de los datos guardados', (
    tester,
  ) async {
    await _pump(
      tester,
      state: const ConnectivityOffline(),
      age: 'hace 3 horas',
    );

    expect(find.text('Sin conexión, datos descargados hace 3 horas'), findsOne);
    expect(find.text(_l10n.update), findsNothing);
  });

  testWidgets('sin red y sin datos no muestra la franja', (tester) async {
    await _pump(tester, state: const ConnectivityOffline());

    expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
    expect(find.text(_l10n.update), findsNothing);
  });

  testWidgets('al volver la red dice "Conexión restablecida" con Actualizar', (
    tester,
  ) async {
    await _pump(tester, state: const ConnectivityRestored(), age: 'recién');

    expect(find.text('Conexión restablecida'), findsOne);
    expect(find.widgetWithText(TextButton, 'Actualizar'), findsOne);
  });

  testWidgets('tocar Actualizar llama a onUpdate', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      state: const ConnectivityRestored(),
      onUpdate: () => calls++,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Actualizar'));
    await tester.pump();

    expect(calls, 1);
  });
}
