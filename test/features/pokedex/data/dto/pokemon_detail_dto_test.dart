import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';

import '../../../../helpers/fixture.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(fixture(name)) as Map<String, dynamic>;

void main() {
  group('PokemonDetailDto.fromApi', () {
    test('arma el detalle de Pikachu con sus datos recortados', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_25.json'));

      expect(detail.id, 25);
      expect(detail.name, 'pikachu');
      expect(detail.types, [PokemonType.electric]);
      expect(detail.heightDecimeters, 4);
      expect(detail.weightHectograms, 60);
      expect(detail.artworkUrl, artworkUrl(25));
    });

    test('las 6 estadísticas salen en el orden de StatKind', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_25.json'));

      expect(detail.stats, const [
        BaseStat(kind: StatKind.hp, value: 35),
        BaseStat(kind: StatKind.attack, value: 55),
        BaseStat(kind: StatKind.defense, value: 40),
        BaseStat(kind: StatKind.specialAttack, value: 50),
        BaseStat(kind: StatKind.specialDefense, value: 50),
        BaseStat(kind: StatKind.speed, value: 90),
      ]);
    });

    test('las habilidades salen con su marca de oculta', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_25.json'));

      expect(detail.abilities, const [
        Ability(name: 'static', isHidden: false),
        Ability(name: 'lightning-rod', isHidden: true),
      ]);
    });

    test('Charizard trae dos tipos, en el orden de slot', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_6.json'));

      expect(detail.types, [PokemonType.fire, PokemonType.flying]);
    });

    test('Bulbasaur trae dos tipos y sus stats', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_1.json'));

      expect(detail.id, 1);
      expect(detail.types, [PokemonType.grass, PokemonType.poison]);
      expect(detail.stats.map((stat) => stat.value), [45, 49, 49, 65, 65, 45]);
    });

    test('ordena tipos y habilidades por slot aunque lleguen desordenados', () {
      final json = _json('pokemon_6.json');
      json['types'] = (json['types'] as List<dynamic>).reversed.toList();
      json['abilities'] = (json['abilities'] as List<dynamic>).reversed
          .toList();

      final detail = PokemonDetailDto.fromApi(json);

      expect(detail.types, [PokemonType.fire, PokemonType.flying]);
      expect(detail.abilities.first.name, 'blaze');
    });

    test('un tipo que no conoce se convierte en unknown', () {
      final json = _json('pokemon_25.json');
      json['types'] = [
        {
          'slot': 1,
          'type': {'name': 'shadow', 'url': ''},
        },
      ];

      final detail = PokemonDetailDto.fromApi(json);

      expect(detail.types, [PokemonType.unknown]);
    });

    test('lanza FormatException si falta un campo requerido', () {
      final json = _json('pokemon_25.json')..remove('height');

      expect(
        () => PokemonDetailDto.fromApi(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si faltan estadísticas', () {
      final json = _json('pokemon_25.json');
      json['stats'] = (json['stats'] as List<dynamic>).take(5).toList();

      expect(
        () => PokemonDetailDto.fromApi(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si una estadística se repite', () {
      final json = _json('pokemon_25.json');
      final stats = json['stats'] as List<dynamic>;
      json['stats'] = [...stats.take(5), stats.first];

      expect(
        () => PokemonDetailDto.fromApi(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si una estadística no es un objeto', () {
      final json = _json('pokemon_25.json');
      json['stats'] = [42];

      expect(
        () => PokemonDetailDto.fromApi(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('lanza FormatException si is_hidden de una habilidad no es bool', () {
      final json = _json('pokemon_25.json');
      final abilities = json['abilities'] as List<dynamic>;
      final first = Map<String, dynamic>.from(abilities.first as Map);
      first['is_hidden'] = 'yes';
      json['abilities'] = [first, ...abilities.skip(1)];

      expect(
        () => PokemonDetailDto.fromApi(json),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('PokemonDetailDto cache', () {
    test('el payload sobrevive a ida y vuelta por JSON', () {
      for (final name in [
        'pokemon_25.json',
        'pokemon_6.json',
        'pokemon_1.json',
      ]) {
        final detail = PokemonDetailDto.fromApi(_json(name));

        final encoded = jsonEncode(PokemonDetailDto.toCacheJson(detail));
        final restored = PokemonDetailDto.fromCacheJson(
          jsonDecode(encoded) as Map<String, dynamic>,
        );

        expect(restored, detail, reason: name);
      }
    });

    test('el payload guarda solo lo recortado, con las 6 estadísticas', () {
      final detail = PokemonDetailDto.fromApi(_json('pokemon_25.json'));

      final payload = PokemonDetailDto.toCacheJson(detail);

      expect(payload.keys, [
        'id',
        'name',
        'height',
        'weight',
        'types',
        'stats',
        'abilities',
      ]);
      expect(payload['stats'], hasLength(6));
    });

    test('lanza FormatException si el payload no tiene el formato', () {
      final payload = PokemonDetailDto.toCacheJson(
        PokemonDetailDto.fromApi(_json('pokemon_25.json')),
      )..remove('stats');

      expect(
        () => PokemonDetailDto.fromCacheJson(payload),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
