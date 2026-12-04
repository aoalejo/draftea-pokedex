/// Tipos de Pokémon de la API. Cualquier slug que no esté acá es [unknown].
enum PokemonType {
  normal('normal'),
  fire('fire'),
  water('water'),
  electric('electric'),
  grass('grass'),
  ice('ice'),
  fighting('fighting'),
  poison('poison'),
  ground('ground'),
  flying('flying'),
  psychic('psychic'),
  bug('bug'),
  rock('rock'),
  ghost('ghost'),
  dragon('dragon'),
  dark('dark'),
  steel('steel'),
  fairy('fairy'),
  unknown('unknown');

  const PokemonType(this.slug);

  /// Nombre del tipo tal como lo entrega la API.
  final String slug;

  static PokemonType fromSlug(String slug) {
    for (final type in values) {
      if (type.slug == slug) {
        return type;
      }
    }
    return unknown;
  }
}
