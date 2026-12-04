const String _spritesBase =
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon';

/// Sprite chico (96 px) que usa el listado.
String spriteUrl(int id) => '$_spritesBase/$id.png';

/// Artwork oficial que usa el detalle.
String artworkUrl(int id) => '$_spritesBase/other/official-artwork/$id.png';
