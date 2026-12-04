import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

void main() {
  group('PokemonType.fromSlug', () {
    test('mapea los 18 slugs de la API a su tipo', () {
      const slugs = {
        'normal': PokemonType.normal,
        'fire': PokemonType.fire,
        'water': PokemonType.water,
        'electric': PokemonType.electric,
        'grass': PokemonType.grass,
        'ice': PokemonType.ice,
        'fighting': PokemonType.fighting,
        'poison': PokemonType.poison,
        'ground': PokemonType.ground,
        'flying': PokemonType.flying,
        'psychic': PokemonType.psychic,
        'bug': PokemonType.bug,
        'rock': PokemonType.rock,
        'ghost': PokemonType.ghost,
        'dragon': PokemonType.dragon,
        'dark': PokemonType.dark,
        'steel': PokemonType.steel,
        'fairy': PokemonType.fairy,
      };

      for (final entry in slugs.entries) {
        expect(PokemonType.fromSlug(entry.key), entry.value, reason: entry.key);
      }
    });

    test('un slug desconocido cae en unknown', () {
      expect(PokemonType.fromSlug('desconocido'), PokemonType.unknown);
    });

    test('hay 19 valores: 18 tipos y unknown', () {
      expect(PokemonType.values, hasLength(19));
    });
  });
}
