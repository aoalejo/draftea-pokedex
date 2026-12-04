import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

void main() {
  group('PokemonSummary', () {
    test('dos ítems con mismo id, nombre y sprite son iguales', () {
      const a = PokemonSummary(id: 25, name: 'pikachu', spriteUrl: 'sprite/25');
      const b = PokemonSummary(id: 25, name: 'pikachu', spriteUrl: 'sprite/25');

      expect(a, equals(b));
    });

    test('cambiar el id, el nombre o el sprite los vuelve distintos', () {
      const base = PokemonSummary(
        id: 25,
        name: 'pikachu',
        spriteUrl: 'sprite/25',
      );

      expect(
        base,
        isNot(
          equals(
            const PokemonSummary(
              id: 26,
              name: 'pikachu',
              spriteUrl: 'sprite/25',
            ),
          ),
        ),
      );
      expect(
        base,
        isNot(
          equals(
            const PokemonSummary(
              id: 25,
              name: 'raichu',
              spriteUrl: 'sprite/25',
            ),
          ),
        ),
      );
      expect(
        base,
        isNot(
          equals(
            const PokemonSummary(
              id: 25,
              name: 'pikachu',
              spriteUrl: 'sprite/26',
            ),
          ),
        ),
      );
    });
  });
}
