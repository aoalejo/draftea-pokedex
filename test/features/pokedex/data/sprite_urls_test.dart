import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';

void main() {
  test('spriteUrl arma el sprite chico desde el id', () {
    expect(
      spriteUrl(25),
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
    );
  });

  test('artworkUrl arma el artwork oficial desde el id', () {
    expect(
      artworkUrl(25),
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/25.png',
    );
  });
}
