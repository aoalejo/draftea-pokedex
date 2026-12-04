import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/theme.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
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
  group('ListSkeleton', () {
    testWidgets('pulsa: la opacidad baja de 1 mientras anima', (tester) async {
      await tester.pumpWidget(_host(const ListSkeleton()));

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
      await tester.pumpWidget(_host(const ListSkeleton(), reduceMotion: true));

      await tester.pump(const Duration(milliseconds: 350));

      expect(
        tester
            .widget<FadeTransition>(find.byType(FadeTransition))
            .opacity
            .value,
        1,
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('ListErrorView', () {
    testWidgets('sin red muestra el mensaje de conexión y reintenta', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        _host(
          ListErrorView(
            failure: const NetworkFailure(),
            onRetry: () => retries++,
          ),
        ),
      );

      expect(find.text('No hay conexión'), findsOneWidget);
      expect(
        find.text('Revisá tu conexión y volvé a intentar.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reintentar'));

      expect(retries, 1);
    });

    testWidgets('otra falla muestra el mensaje genérico', (tester) async {
      await tester.pumpWidget(
        _host(
          ListErrorView(failure: const UnexpectedFailure(), onRetry: () {}),
        ),
      );

      expect(find.text('Algo salió mal'), findsOneWidget);
      expect(find.text('No pudimos cargar la Pokédex.'), findsOneWidget);
    });
  });

  testWidgets('ListEmptyView muestra el título de vacío', (tester) async {
    await tester.pumpWidget(_host(const ListEmptyView()));

    expect(find.text('No hay Pokémon para mostrar'), findsOneWidget);
  });

  testWidgets('EndOfListFooter muestra el final de la Pokédex', (tester) async {
    await tester.pumpWidget(_host(const EndOfListFooter()));

    expect(find.text('Llegaste al final de la Pokédex'), findsOneWidget);
  });

  group('LoadMoreFailedFooter', () {
    testWidgets('sin red dice que no hay conexión y reintenta', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        _host(
          LoadMoreFailedFooter(
            failure: const NetworkFailure(),
            onRetry: () => retries++,
          ),
        ),
      );

      expect(
        find.text('Sin conexión: no se pueden cargar más'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reintentar'));

      expect(retries, 1);
    });

    testWidgets('otra falla dice que no se pudo cargar más', (tester) async {
      await tester.pumpWidget(
        _host(
          LoadMoreFailedFooter(
            failure: const UnexpectedFailure(),
            onRetry: () {},
          ),
        ),
      );

      expect(find.text('No se pudieron cargar más Pokémon'), findsOneWidget);
    });

    testWidgets('el texto del pie llega a la semántica (V15)', (tester) async {
      await tester.pumpWidget(
        _host(
          LoadMoreFailedFooter(failure: const NetworkFailure(), onRetry: () {}),
        ),
      );

      expect(
        find.bySemanticsLabel('Sin conexión: no se pueden cargar más'),
        findsOneWidget,
      );
      expect(
        tester
            .getSemantics(find.text('Sin conexión: no se pueden cargar más'))
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
    });
  });

  group('LoadingMoreBar', () {
    testWidgets('animada cuando no hay reducir movimiento', (tester) async {
      await tester.pumpWidget(_host(const LoadingMoreBar()));

      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );
    });

    testWidgets('con reducir movimiento queda estática al 100 %', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const LoadingMoreBar(), reduceMotion: true),
      );

      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1,
      );
    });
  });
}
