# Fixtures de la PokéAPI

Respuestas reales de la PokéAPI (`https://pokeapi.co/api/v2/`), guardadas tal cual.
Se descargaron el **4/12/2026** con `curl -sSf`. Los tests las leen con `fixture(name)`
(`test/helpers/fixture.dart`), sin red.

| Archivo | Pedido |
|---|---|
| `pokemon_page_offset0_limit30.json` | `GET /pokemon?offset=0&limit=30` (primera página del listado) |
| `pokemon_page_offset1020_limit5.json` | `GET /pokemon?offset=1020&limit=5` (borde del catálogo) |
| `pokemon_25.json` | `GET /pokemon/25/` (Pikachu) |
| `pokemon_6.json` | `GET /pokemon/6/` (Charizard) |
| `pokemon_1.json` | `GET /pokemon/1/` (Bulbasaur) |

Nota: el `count` de la API hoy es 1351, porque también lista variaciones (#10001 en
adelante). El catálogo de la app termina en el #1025 (D9) y eso se aplica en el código,
no en los fixtures.
