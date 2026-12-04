import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_page_dto.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';

import '../../../../helpers/fixture.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(fixture(name)) as Map<String, dynamic>;

void main() {
  group('PokemonPageDto.fromApi', () {
    test('la primera página trae 30 ítems y hay más páginas', () {
      final page = PokemonPageDto.fromApi(
        _json('pokemon_page_offset0_limit30.json'),
        0,
      );

      expect(page.offset, 0);
      expect(page.items, hasLength(30));
      expect(page.items.first.id, 1);
      expect(page.items.first.name, 'bulbasaur');
      expect(page.hasMore, isTrue);
    });

    test('la última página trae 5 ítems (#1021 a #1025) y no hay más', () {
      final page = PokemonPageDto.fromApi(
        _json('pokemon_page_offset1020_limit5.json'),
        1020,
      );

      expect(page.items, hasLength(5));
      expect(page.items.map((item) => item.id), [1021, 1022, 1023, 1024, 1025]);
      expect(page.hasMore, isFalse);
    });

    test('arma el sprite de cada ítem a partir de su id', () {
      final page = PokemonPageDto.fromApi(
        _json('pokemon_page_offset1020_limit5.json'),
        1020,
      );

      final first = page.items.first;
      expect(first.spriteUrl, spriteUrl(1021));
    });

    test('descarta los resultados con URL sin id válido', () {
      final page = PokemonPageDto.fromApi({
        'results': [
          {'name': 'uno', 'url': 'https://pokeapi.co/api/v2/pokemon/1/'},
          {'name': 'cero', 'url': 'https://pokeapi.co/api/v2/pokemon/0/'},
          {'name': 'fuera', 'url': 'https://pokeapi.co/api/v2/pokemon/1026/'},
          {'name': 'otro-host', 'url': 'https://example.com/pokemon/2/'},
          {'name': 'dos', 'url': 'https://pokeapi.co/api/v2/pokemon/2/'},
        ],
      }, 0);

      expect(page.items.map((item) => item.name), ['uno', 'dos']);
    });

    test('lanza FormatException si falta la lista de resultados', () {
      expect(
        () => PokemonPageDto.fromApi({'count': 1351}, 0),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si un resultado no es un objeto', () {
      expect(
        () => PokemonPageDto.fromApi({
          'results': ['bulbasaur'],
        }, 0),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si un resultado no tiene nombre o URL', () {
      expect(
        () => PokemonPageDto.fromApi({
          'results': [
            {'name': 'bulbasaur'},
          ],
        }, 0),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('PokemonPageDto cache payload', () {
    test('toCacheJson guarda solo offset, id y nombre de cada ítem', () {
      final page = PokemonPageDto.fromApi(
        _json('pokemon_page_offset1020_limit5.json'),
        1020,
      );

      final json = PokemonPageDto.toCacheJson(page);

      expect(json.keys, unorderedEquals(['offset', 'items']));
      expect(json['offset'], 1020);
      expect((json['items'] as List).first, {
        'id': 1021,
        'name': 'raging-bolt',
      });
    });

    test('fromCacheJson devuelve la misma página que se guardó', () {
      final page = PokemonPageDto.fromApi(
        _json('pokemon_page_offset0_limit30.json'),
        0,
      );

      final restored = PokemonPageDto.fromCacheJson(
        PokemonPageDto.toCacheJson(page),
      );

      expect(restored, page);
      expect(restored, isA<PokemonPage>());
    });

    test('fromCacheJson lanza FormatException si falta un campo', () {
      expect(
        () => PokemonPageDto.fromCacheJson({'items': <dynamic>[]}),
        throwsA(isA<FormatException>()),
      );
    });

    test('fromCacheJson lanza FormatException si un ítem tiene otro tipo', () {
      expect(
        () => PokemonPageDto.fromCacheJson({
          'offset': 0,
          'items': [
            {'id': '1', 'name': 'bulbasaur'},
          ],
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
