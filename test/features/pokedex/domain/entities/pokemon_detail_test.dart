import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

PokemonDetail _bulbasaur({
  int heightDecimeters = 7,
  int weight = 69,
  String artworkUrl = 'artwork/1',
}) {
  return PokemonDetail(
    id: 1,
    name: 'bulbasaur',
    artworkUrl: artworkUrl,
    types: const [PokemonType.grass, PokemonType.poison],
    heightDecimeters: heightDecimeters,
    weightHectograms: weight,
    stats: const [
      BaseStat(kind: StatKind.hp, value: 45),
      BaseStat(kind: StatKind.attack, value: 49),
      BaseStat(kind: StatKind.defense, value: 49),
      BaseStat(kind: StatKind.specialAttack, value: 65),
      BaseStat(kind: StatKind.specialDefense, value: 65),
      BaseStat(kind: StatKind.speed, value: 45),
    ],
    abilities: const [
      Ability(name: 'overgrow', isHidden: false),
      Ability(name: 'chlorophyll', isHidden: true),
    ],
  );
}

void main() {
  group('StatKind', () {
    test('tiene los 6 valores en el orden de la UI, con su slug de la API', () {
      expect(StatKind.values, [
        StatKind.hp,
        StatKind.attack,
        StatKind.defense,
        StatKind.specialAttack,
        StatKind.specialDefense,
        StatKind.speed,
      ]);
      expect(StatKind.values.map((kind) => kind.slug), [
        'hp',
        'attack',
        'defense',
        'special-attack',
        'special-defense',
        'speed',
      ]);
    });
  });

  group('BaseStat y Ability', () {
    test('son iguales por valor', () {
      expect(
        const BaseStat(kind: StatKind.speed, value: 45),
        equals(const BaseStat(kind: StatKind.speed, value: 45)),
      );
      expect(
        const Ability(name: 'overgrow', isHidden: false),
        equals(const Ability(name: 'overgrow', isHidden: false)),
      );
    });
  });

  group('PokemonDetail', () {
    test('dos detalles con los mismos datos son iguales', () {
      expect(_bulbasaur(), equals(_bulbasaur()));
    });

    test('cambiar un dato lo vuelve distinto', () {
      expect(_bulbasaur(), isNot(equals(_bulbasaur(weight: 70))));
    });

    test(
      'dos detalles que solo difieren en la URL del artwork no son iguales',
      () {
        expect(
          _bulbasaur(),
          isNot(equals(_bulbasaur(artworkUrl: 'artwork/other'))),
        );
      },
    );

    test('heightMeters divide los decímetros por 10', () {
      expect(_bulbasaur(heightDecimeters: 7).heightMeters, 0.7);
      expect(_bulbasaur(heightDecimeters: 4).heightMeters, 0.4);
    });

    test('weightKilograms divide los hectogramos por 10', () {
      expect(_bulbasaur(weight: 69).weightKilograms, 6.9);
      expect(_bulbasaur(weight: 60).weightKilograms, 6.0);
    });
  });
}
