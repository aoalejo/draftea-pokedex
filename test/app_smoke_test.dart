import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/main.dart';

void main() {
  testWidgets('la app arranca en español y muestra "Pokédex"', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const PokedexApp());

    expect(find.text('Pokédex'), findsOneWidget);
  });
}
