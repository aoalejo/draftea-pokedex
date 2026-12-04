# Data Model · Pokédex con listado paginado, detalle y offline

Fase 1 del plan. Los términos siguen el [glosario](../../docs/GLOSSARY.md). El contrato del repositorio y la forma de los estados se cerraron en el grill del plan (D22 y D23).

## Dominio (`lib/features/pokedex/domain/`, Dart puro)

### `PokemonSummary`: un ítem del listado

| Campo | Tipo | Regla |
|---|---|---|
| `id` | `int` | Número de Pokédex, de 1 a 1025. Sale de la URL del resultado (ver Validaciones). |
| `name` | `String` | Slug tal como lo entrega la API (`mr-mime`). El formato legible ("Mr Mime") se arma en `presentation`. |
| `spriteUrl` | `String` | Lo arma la capa `data` a partir del `id` (sprite de 96 px). |

### `PokemonPage`: un tramo del catálogo

| Campo | Tipo | Regla |
|---|---|---|
| `offset` | `int` | Múltiplo de 30, de 0 a 1020. |
| `items` | `List<PokemonSummary>` | Hasta 30, en orden de número y sin repetidos. La última página trae 5. |
| `hasMore` | `bool` | `offset + items.length < 1025`. |

### `PokemonDetail`: el detalle

| Campo | Tipo | Regla |
|---|---|---|
| `id` | `int` | De 1 a 1025 (o más si algún día se activan las variaciones). |
| `name` | `String` | Slug de la API. |
| `types` | `List<PokemonType>` | 1 o 2, ordenados por `slot`. Un tipo desconocido se convierte en `PokemonType.unknown`. |
| `heightDecimeters` | `int` | Mayor que 0. El getter `heightMeters` divide por 10. |
| `weightHectograms` | `int` | Mayor que 0. El getter `weightKilograms` divide por 10. |
| `stats` | `List<BaseStat>` | Exactamente 6, en orden fijo: `hp`, `attack`, `defense`, `specialAttack`, `specialDefense`, `speed`. |
| `abilities` | `List<Ability>` | De 1 a 3, ordenadas por `slot`. Cada una con `name` (slug) e `isHidden`. |
| `artworkUrl` | `String` | La arma `data` a partir del `id` (artwork oficial). |

- **`BaseStat`:** `kind` (enum de 6 valores) y `value` (`int`, de 1 a 255). Las barras de la UI son proporcionales a 255.
- **`PokemonType`:** enum con los 18 tipos más `unknown`. Las etiquetas en español salen de la tabla de l10n (D6), con el slug como clave.

### Errores tipados (`lib/core/errors/`)

`Failure` es una clase sellada con tres casos:
- `NetworkFailure`: sin red, timeout o conexión cortada.
- `NotFoundFailure`: 404, o un id inválido en la ruta.
- `UnexpectedFailure`: cualquier otro status, o JSON que no cumple el contrato.

### `Resource<T>`: lo que emite el repositorio (D22)

Es una clase sellada:
- `ResourceData<T>(value, source, fetchedAt)`: `source` puede ser `cache` o `network`. La vigencia no viaja en el `Resource`: si lo guardado está vencido, el repositorio lo emite igual (`source: cache`) y después emite lo remoto (ver contracts/repository.md).
- `ResourceFailure<T>(failure, cached)`: `cached` es lo último que se mostró, si había algo, para que la UI lo conserve.

## Datos (`lib/features/pokedex/data/`)

### Campos que se consumen de la API (y se guardan recortados)

- **Página** (`GET /pokemon?offset&limit`): `results[].name` y `results[].url`. `count` y `next` se ignoran, porque el fin del catálogo es el #1025 (D9).
- **Detalle** (`GET /pokemon/{id}`): `id`, `name`, `height`, `weight`, `types[].slot`, `types[].type.name`, `stats[].stat.name`, `stats[].base_stat`, `abilities[].ability.name`, `abilities[].is_hidden` y `abilities[].slot`. El resto (por ejemplo `moves`, el 93 % del peso) se descarta al parsear.

### `CacheEntry`: lo que se guarda en `hive_ce` (ver [contracts/local-storage.md](contracts/local-storage.md))

| Campo | Tipo | Regla |
|---|---|---|
| `schemaVersion` | `int` | Hoy vale 1. Si no coincide, la entrada se descarta. |
| `fetchedAt` | `String` (ISO-8601 UTC) | El momento de la última descarga correcta (200 o 304). |
| `maxAgeSeconds` | `int` | El `max-age` de `Cache-Control`, o 86400 si no viene. |
| `etag` | `String?` | Solo en mobile (en web no es legible). |
| `payload` | `Map` | El DTO recortado (página o detalle). |

- **Vigente:** `fetchedAt + maxAgeSeconds > ahora`.
- **Antigüedad:** `ahora − fetchedAt`. En el listado se toma la mínima `fetchedAt` de las páginas cargadas, o sea la más vieja.

## Validaciones

| Qué | Regla | Si falla |
|---|---|---|
| Id desde la URL del listado | `^https://pokeapi\.co/api/v2/pokemon/(\d+)/$` y `1 ≤ id ≤ 1025` | Se descarta el ítem y se registra en el log de debug. |
| `:id` de la ruta | `^[1-9]\d{0,4}$` | Pantalla "no encontrado", **sin consultar** (FR-024). |
| Detalle de la API | Están los campos requeridos y hay 6 estadísticas conocidas | `UnexpectedFailure`. |
| Entrada de la caché | `schemaVersion` coincide, los campos son del tipo esperado y el payload parsea | Se borra la entrada y se sigue como si no hubiera nada (FR-018). |

## Transiciones de estado (D23)

### `PokemonListCubit`

```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> Loaded: datos (guardados o de red)
  Loading --> Empty: 0 ítems
  Loading --> Error: falla sin datos
  Error --> Loading: reintentar
  Loaded --> Loaded: cargar más (idle → loading → idle o failed)
  Loaded --> Loaded: refrescar o actualizar (trae la página 1 de nuevo)
```

`Loaded` lleva: `items`, `hasMore`, `loadMore` (`idle`, `loading` o `failed(failure)`), `oldestFetchedAt` e `isRefreshing`.

### `PokemonDetailCubit`

```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> Loaded
  Loading --> NotFound
  Loading --> Error
  Error --> Loading: reintentar
  Loaded --> Loaded: refrescar o actualizar
```

`Loading` y `Error` pueden llevar un `preview` (`PokemonSummary`) cuando se llega desde el listado (US2-2).

### `ConnectivityCubit` (a nivel app)

```mermaid
stateDiagram-v2
  [*] --> Online
  Online --> Offline: el plugin no ve red, o falla una consulta por red
  Offline --> Restored: el plugin ve red, o una consulta responde bien
  Restored --> Online: la persona toca "Actualizar" o refresca
  Restored --> Offline: se vuelve a cortar
```

- `Offline` muestra la franja "Sin conexión, datos descargados hace …".
- `Restored` muestra "Conexión restablecida" con el botón "Actualizar".
- Un refresco de la persona que responde bien pasa por `Restored` (lo marca el interceptor al recibir la respuesta) y enseguida la pantalla llama a `acknowledge()` (T041), así que termina en `Online`. `acknowledge()` no hace nada en `Online` ni en `Offline`.
