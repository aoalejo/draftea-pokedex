import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_skeleton.dart';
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

void main() {
  testWidgets('pulsa: la opacidad baja de 1 mientras anima', (tester) async {
    await tester.pumpWidget(_host(const DetailSkeleton()));

    await tester.pump(const Duration(milliseconds: 350));

    final double opacity = tester
        .widget<FadeTransition>(find.byType(FadeTransition))
        .opacity
        .value;
    expect(opacity, lessThan(1));
    expect(opacity, greaterThanOrEqualTo(0.45));
  });

  testWidgets('con reducir movimiento queda en opacidad 1 y sin animar', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const DetailSkeleton(), reduceMotion: true));

    await tester.pump(const Duration(milliseconds: 350));

    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      1,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
