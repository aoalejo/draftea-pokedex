import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

List<PokemonSummary> _range(int fromId, int count) => [
  for (var id = fromId; id < fromId + count; id++)
    PokemonSummary(id: id, name: 'pokemon-$id', spriteUrl: 'sprite/$id'),
];

void main() {
  group('PokemonPage', () {
    test(
      'páginas con mismo offset e ítems son iguales (comparación por valor)',
      () {
        final a = PokemonPage(offset: 0, items: _range(1, 3));
        final b = PokemonPage(offset: 0, items: _range(1, 3));

        expect(a, equals(b));
      },
    );

    test('páginas con distinto offset o ítems no son iguales', () {
      final base = PokemonPage(offset: 0, items: _range(1, 3));

      expect(base, isNot(equals(PokemonPage(offset: 30, items: _range(1, 3)))));
      expect(base, isNot(equals(PokemonPage(offset: 0, items: _range(1, 2)))));
    });

    test('hasMore es true mientras no se llegó al #1025', () {
      final page = PokemonPage(offset: 0, items: _range(1, 30));

      expect(page.hasMore, isTrue);
    });

    test('hasMore es false en la última página (#1021 a #1025)', () {
      final page = PokemonPage(offset: 1020, items: _range(1021, 5));

      expect(page.hasMore, isFalse);
    });
  });
}
