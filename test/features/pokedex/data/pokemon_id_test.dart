import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/data/pokemon_id.dart';

void main() {
  group('pokemonIdFromUrl', () {
    test('saca el id de una URL válida del listado', () {
      expect(pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/25/'), 25);
      expect(pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/1/'), 1);
    });

    test('acepta el último id del catálogo, el 1025', () {
      expect(pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/1025/'), 1025);
    });

    test('devuelve null si la URL no termina en barra', () {
      expect(pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/25'), isNull);
    });

    test('devuelve null si la URL tiene texto de más', () {
      expect(
        pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/25/extra/'),
        isNull,
      );
      expect(pokemonIdFromUrl('no es una url'), isNull);
      expect(pokemonIdFromUrl(''), isNull);
    });

    test('devuelve null si el host no es la PokéAPI', () {
      expect(
        pokemonIdFromUrl('https://ejemplo.com/api/v2/pokemon/25/'),
        isNull,
      );
    });

    test('devuelve null para ids fuera de 1..1025', () {
      expect(pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/0/'), isNull);
      expect(
        pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/1026/'),
        isNull,
      );
      expect(
        pokemonIdFromUrl('https://pokeapi.co/api/v2/pokemon/10001/'),
        isNull,
      );
    });
  });
}
