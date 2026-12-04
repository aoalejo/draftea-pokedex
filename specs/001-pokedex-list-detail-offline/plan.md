# Implementation Plan: Pokédex con listado paginado, detalle y offline

**Branch**: `001-pokedex-list-detail-offline` | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-pokedex-list-detail-offline/spec.md`

**Estado**: cerrado después del grill (4/12). Todas las decisiones, de D1 a D26, están en [`docs/DECISIONS.md`](../../docs/DECISIONS.md). Las propuestas P-A a P-E se resolvieron como D22 (streams), D23 (estados sellados), D25 (sin `get_it`), D24 (tests y goldens) y D26 (tema y grill visual).

## Summary

Una Pokédex en Flutter para iOS, Android y web con tres capas por feature: `presentation` (Cubits y widgets), `domain` (Dart puro) y `data` (PokéAPI y caché local). El listado pagina de a 30 sobre `/pokemon` hasta el #1025, sin consultas por ítem: el id sale de la URL de cada resultado y la imagen se arma a partir del id. El detalle sale de `/pokemon/{id}` y se guarda recortado.

El motor offline respeta la vigencia que declara la API (24 h), muestra lo guardado al instante, revalida lo vencido (con `If-None-Match` en mobile y con la caché HTTP del navegador en web) y avisa del estado de la red con una franja que no depende de si hubo consulta. En web, las URLs llevan `#` para que el service worker de Flutter permita recargar cualquier pantalla sin red.

## Technical Context

**Language/Version**: Dart 3.9.2 con Flutter 3.35.7, fijado con FVM (`.fvmrc`). No se sube de versión (D20).

**Primary Dependencies** (versiones que resuelve `pub` para este SDK, verificadas el 4/12):

| Paquete | Versión | Para qué | Decisión |
|---|---|---|---|
| `flutter_bloc` / `bloc` | 9.1.2 / 9.2.2 | Cubits; también `RepositoryProvider` y `BlocProvider` | Constitución III |
| `equatable` | 3.0.0 | Estados y entidades comparables por valor | Constitución III |
| `dio` | 5.11.1 | HTTP con timeouts de conexión y recepción, interceptores (log de red y estado de red) y 304 | D12 |
| `hive_ce` / `hive_ce_flutter` | 2.24.0 / 2.3.4 | Caché local; en web usa IndexedDB | D11, ADR 0001 |
| `go_router` | 17.2.3 | Rutas `/` y `/pokemon/:id` con URLs `#` | D13, ADR 0002 |
| `connectivity_plus` | 7.3.2 | Señal de red del dispositivo para la franja del aviso | D14 |
| `cached_network_image` | 3.4.1 | Caché de imágenes en disco en mobile | D16 |
| `flutter_localizations` (SDK) + `intl` | SDK / 0.20.2 | `gen-l10n` con ARB, formato es-AR | D17 |
| `bloc_test` / `mocktail` (dev) | 10.0.1 / 1.0.5 | Tests de Cubits y dobles de prueba | Constitución VI |

**Storage**: `hive_ce` con cajas de mapas JSON versionados (`schemaVersion`, `fetchedAt`, `maxAge`, `etag`); ver [contracts/local-storage.md](contracts/local-storage.md).

**Testing**: `flutter_test`, `bloc_test` y `mocktail`, con fixtures JSON reales de la PokéAPI en `test/fixtures/`. E2E en web con Playwright (Node 22 y TypeScript) en `e2e/` (D19). Estrategia, meta de cobertura (al menos 80 % en `domain` y `data`) y golden tests básicos según D24.

**Target Platform**: iOS y Android (dispositivos de medición: Redmi Note 13 Pro+ y iPhone 11) y web en Chrome. La web se compila con `--no-web-resources-cdn` para que CanvasKit quede dentro de la app (D3).

**Project Type**: app móvil y web (un solo proyecto Flutter, sin backend).

**Performance Goals**: SC-001 (primera página en menos de 2 s), SC-002 (menos de 50 KB por página), SC-004 (menos de 1 s offline) y SC-009 (60 fps en el Redmi y el iPhone, en modo profile).

**Constraints**:
- Offline en las tres plataformas, y en web también al recargar (D3).
- Ninguna consulta por ítem en el listado.
- Timeout de 10 s para conectar y de 15 s sin recibir datos (D6).
- Ninguna fuente descargada al iniciar (D7, D15).
- CSP en web (D18).
- Textos preparados para traducirse (D17).

**Scale/Scope**: 1025 Pokémon (35 páginas de 30), 2 pantallas (listado y detalle) más "no encontrado", 3 layouts por ancho (600, 840 y 1200 px) y landscape.

## Constitution Check

*GATE: debe pasar antes de la Fase 0. Se revisa de nuevo después de la Fase 1.*

| Principio | Estado | Cómo se cumple |
|---|---|---|
| I. Alcance chico, bien resuelto | ✅ | La spec separa P1 a P4 de "Low Priority", y cada ítem de baja prioridad pide un grill propio antes de empezar (D1). |
| II. Capas desacopladas | ✅ | `domain` sin Flutter, `dio` ni `hive`. Los Cubits dependen de la interfaz `PokemonRepository`, y las dependencias se inyectan por constructor con `RepositoryProvider` y `BlocProvider`, sin `get_it` (D25). |
| III. Estado con Cubit, explícito | ✅ | Estados sellados e inmutables, comparables por valor (D23). Sin `setState` para estado de negocio. |
| IV. Offline primero, remoto como verdad | ✅ con nota | Se muestra lo guardado al instante y gana el remoto cuando se consulta. D2 refina el principio, sin contradecirlo: mientras el dato está vigente no se consulta. Cada dato lleva `schemaVersion` y `fetchedAt`, y `hive_ce` funciona igual en mobile y web. |
| V. Pocos requests, imágenes sin N+1 | ✅ | El id sale de la URL del resultado y la imagen se arma a partir del id. El detalle se pide solo al abrirlo, y no se repiten pedidos en curso. |
| VI. Tests donde está el riesgo | ✅ | Se testean Cubits, repositorio (los 4 escenarios mínimos y más) y DTOs, más widget tests de los estados y golden tests básicos (D24). |
| VII. Commits chicos y legibles | ✅ | Un commit por tarea de `tasks.md`, con Conventional Commits. |
| Restricciones técnicas | ✅ | Flutter 3.35.7 con FVM. Plataformas iOS, Android y Chrome. Navegación por URL con botón atrás y links directos (con `#`, D13). Sin secretos en la app. Cada dependencia, justificada en la tabla de arriba. |

Sin violaciones; no hace falta "Complexity Tracking". **Revisión después de la Fase 1** (data-model y contratos): sigue sin violaciones. El contrato del repositorio (D22), los estados (D23) y el armado de dependencias (D25) respetan II y III.

## Arquitectura

### Flujo de datos

```mermaid
flowchart LR
  UI[Widgets] -->|acciones| C[Cubits]
  C -->|estados sellados| UI
  C --> R[PokemonRepository<br/>interfaz en domain]
  R -.implementa.-> RI[PokemonRepositoryImpl]
  RI --> L[(PokemonLocalDataSource<br/>hive_ce)]
  RI --> P[CachePolicy<br/>vigencia, ETag]
  RI --> RD[PokeApiRemoteDataSource]
  RD --> D[dio]
  D --> API[(PokéAPI)]
  D -.interceptor.-> M[ConnectionMonitor]
  CP[connectivity_plus] --> M
  M --> CC[ConnectivityCubit<br/>a nivel app]
  CC --> B[Franja de aviso]
```

### Motor de caché (D2, D12; FR-013 a FR-019, FR-030)

Para cada recurso (una página o un detalle), el repositorio hace esto:

1. Lee lo guardado y lo valida (`schemaVersion` y campos requeridos). Si no es válido, lo borra y sigue como si no hubiera nada.
2. **Vigente** (`fetchedAt + maxAge > ahora`) y sin pedido de refresco: entrega lo guardado y **no consulta**.
3. **Vencido**, o si la persona refrescó: entrega lo guardado al instante (si hay) y consulta. En mobile manda `If-None-Match` con el ETag guardado; en web el ETag no es legible por CORS y el navegador revalida solo con su caché HTTP.
   - **200:** recorta, guarda (con `fetchedAt` nuevo, `maxAge` leído de `Cache-Control` y el ETag) y entrega lo nuevo.
   - **304:** actualiza `fetchedAt` y entrega lo mismo con la antigüedad renovada.
   - **Falla de red:** si había algo guardado, se sigue mostrando y la franja avisa; si no había nada, error de red.
   - **404:** "no encontrado". **Cualquier otra respuesta:** error inesperado.
4. No repite un pedido que ya está en curso para la misma clave (FR-005).

El repositorio lo expone como `Stream<Resource<T>>` (D22); ver [contracts/repository.md](contracts/repository.md).

### Paginación (D6, D9; FR-003 a FR-007)

- Páginas de 30: `offset = 30 × n` y `limit = min(30, 1025 − offset)`, así que la última página (offset 1020) pide exactamente 5 y nunca trae variaciones.
- `hasMore = offset + limit < 1025`.
- La siguiente página se pide cuando se hace visible el ítem que está a 10 del final de lo cargado. Si lo cargado no llena la pantalla, se sigue pidiendo.
- El id se extrae con la regex estricta `^https://pokeapi\.co/api/v2/pokemon/(\d+)/$`. Un resultado que no la cumple se descarta y se registra en el log.

### Estado de red (D2, D8, D14; FR-015, FR-031)

- `ConnectionMonitor` (en `core`) junta dos señales: el stream de `connectivity_plus` y lo que reporta un interceptor de `dio` (falla de red o respuesta correcta).
- `ConnectivityCubit` (a nivel app) pasa por tres estados: `online`, `offline` y `restored`. El último muestra "Conexión restablecida" con el botón "Actualizar" hasta que la persona actualiza o refresca.
- La franja sale en la pantalla activa. Su antigüedad la aporta el Cubit de esa pantalla: en el listado, la de la página más vieja que está cargada.

### Rutas (D13; FR-023, FR-024)

- `go_router` con la estrategia de URL por defecto de Flutter web, que ya es con `#`. Rutas: `/` (listado) y `/pokemon/:id` (detalle).
- El `:id` se valida con `^[1-9]\d{0,4}$` **antes** de consultar. Si no cumple, se muestra "no encontrado" sin consultar; si el servicio responde 404, la misma pantalla.

### Imágenes (D16; FR-006, FR-008)

- Sprite chico: `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/{id}.png`.
- Artwork del detalle: `…/sprites/pokemon/other/official-artwork/{id}.png`.
- Un widget `PokemonImage` decide la implementación: `CachedNetworkImage` en mobile e `Image.network` en web. Tiene tamaño fijo, un reemplazo mientras carga y otro si falla.

### Localización (D10, D17; FR-035)

- `gen-l10n` con `lib/l10n/app_es.arb`. Ningún texto de la interfaz se escribe en el código.
- Números (`0,4 m`) y fechas con `intl` para es-AR. La antigüedad ("recién", "hace N minutos", etc.) la arma un formateador propio con textos del ARB.

### Fuentes (D7, D15; FR-033)

- Roboto incluida como asset, con los pesos que usa Material.
- Pendiente de verificar en esta fase: que la build web no pida nada a `fonts.gstatic.com` al iniciar. Ver [research.md](research.md).

### Seguridad (D18; FR-024, FR-029, FR-034)

1. CSP con `<meta>` en `web/index.html`; borrador en [research.md](research.md). Si resulta costosa, sigue siendo requisito, pero se hace después de asegurar el resto, como tarea propia.
2. Validación de entradas: el id de la ruta, los ids del listado y los datos guardados.
3. Un hook `.githooks/pre-commit` con `gitleaks`, que se activa con `git config core.hooksPath .githooks`.
4. El log de red (interceptor) solo corre en debug.

### Harness E2E (D19)

- **Nivel 1:** tests de Flutter.
- **Nivel 2:** Playwright determinista contra `flutter build web --release --no-web-resources-cdn --dart-define=E2E=true`, servida en `localhost`. El flag `E2E` activa la semántica, para buscar los elementos por rol y etiqueta.
- **Nivel 3:** un runner de agente con herramientas acotadas y un LLM configurable por variables de entorno.
- Casos de uso en `e2e/casos/` y resultados en `e2e/out/`, que está ignorado.

### Tema base y mockups

El diseño se cerró en el grill visual, con mockups HTML en `docs/mockups/` (D26, D27, D28 y D30). Los detalles están en [contracts/ui.md](contracts/ui.md#identidad-visual).

- **Tema:** Material 3 con `ColorScheme.fromSeed(seedColor: #E21C25, dynamicSchemeVariant: fidelity)`. La barra superior va en rojo con texto blanco; las superficies son neutras, y grafito en modo oscuro. La fuente es Roboto.
- **Colores de tipo:** una `ThemeExtension` con los 18 colores saturados (WikiDex). El color del texto encima lo decide un helper `onColorFor(color)`, que elige blanco u oscuro según el contraste AA.
- **Color de cada Pokémon (D30):**
  - `colorPredominante(Uint8List rgba)`, en `lib/core/color/`, es pura y se prueba sin Flutter.
  - Un envoltorio saca los bytes de la `ImageProvider` de la miniatura.
  - Un `PokemonColorCache` (mapa de id a color) se provee en la raíz con `RepositoryProvider`.
  - El widget de la tarjeta pide el color cuando aparece, y el detalle lo reutiliza. Si se entra por un link directo, lo calcula desde el sprite.
  - Si no hay color: la tarjeta queda neutra y la cabecera usa el color del tipo principal.
  - Para los goldens, la función se inyecta.
- **Pantallas:**
  - **Listado:** tarjetas teñidas al 10 % con el sprite en un círculo blanco con borde rojo y el número grande de fondo en blanco. Mientras llega la página siguiente, una barra lineal fina al pie.
  - **Detalle:** cabecera del color del Pokémon, tipos en píldoras y barras del color de la cabecera.
  - **Franja de conexión:** gris neutro cuando no hay red y tono suave con "Actualizar" cuando vuelve.

## Decisiones del grill del plan (todas resueltas)

| Id | Tema | Recomendación del agente | Alternativas |
|---|---|---|---|
| ~~P-A~~ | **Resuelta: D22 (streams)** · Contrato del repositorio | `Stream<Resource<T>>`. El repositorio emite primero lo guardado y después lo remoto, o una falla tipada. El Cubit solo traduce eventos a estados y no sabe nada de vigencia. | Futures separados (`cached()` y `fetch()`) con la orquestación en el Cubit. Es más simple de leer, pero mete la política de caché en `presentation`. |
| ~~P-B~~ | **Resuelta: D23 (sellados)** · Estados del listado y del detalle | Clases selladas de primer nivel (`Loading`, `Loaded`, `Empty`, `Error`). Dentro de `Loaded`, un enum para "cargar más" (`idle`, `loading`, `failed`) y los datos de antigüedad. El detalle tiene `Loading(preview?)`, `Loaded`, `NotFound` y `Error(preview?)`. | Una sola clase con un enum `status` y `copyWith`: más corta para paginar, pero permite combinaciones que se contradicen. |
| ~~P-C~~ | **Resuelta: D25 (sin `get_it`, se mantiene la constitución)** · Inyección de dependencias | Un único lugar (`lib/app/bootstrap.dart`) arma Dio, las cajas de Hive, las fuentes de datos y el repositorio, y los provee con `RepositoryProvider`. Cada ruta crea su Cubit con `BlocProvider`, y los tests construyen todo a mano. | `get_it` (un localizador global, que la constitución II descarta) y `riverpod` (no aplica: el enunciado exige Cubit). |
| ~~P-D~~ | **Resuelta: D24 (con golden tests básicos)** · Tests y cobertura | **Unitarios:** `CachePolicy`, extracción de ids, DTOs con fixtures reales, formateador de antigüedad y validación de ruta. **Repositorio:** online, offline con caché, offline sin caché, vencido con 200, vencido con 304, 404, error, caché dañada y pedidos duplicados. **`bloc_test`:** los 3 Cubits. **Widgets:** listado (cargando → datos, cargando → error → reintentar, final de lista), franja sin conexión y restablecida, esqueleto del detalle. **Nivel 2:** 10 casos. **Cobertura:** al menos 80 % en `domain` y `data`, reportada en el README. | Sin meta de cobertura, o con golden tests (descartados: dependen de las fuentes y de la plataforma). |
| ~~P-E~~ | **Resuelta: D26 (grill visual antes de las tareas)** · Tema base y grill visual | Material 3 con `ColorScheme.fromSeed` (rojo Pokédex), claro y oscuro según el sistema, y Roboto. **Antes de `/speckit-tasks`**, un grill visual corto con un mockup HTML: listado en los 3 anchos, detalle vertical y horizontal, y los estados (esqueleto, error, vacío, final de lista, franja sin conexión y restablecida). | Hacer el grill visual recién antes de las tareas de UI, después de la capa de datos: ahorra tiempo ahora, pero las tareas de UI quedan menos definidas. |

## Orden de entrega (insumo para `/speckit-tasks`)

1. **Base:** dependencias, lints, `gen-l10n`, Roboto, hook de `gitleaks` y el armado de dependencias.
2. **P1:** dominio, fuente remota, repositorio sin caché, `PokemonListCubit`, página del listado con estados e imágenes, y sus tests.
3. **P2:** detalle con su Cubit, el esqueleto, "no encontrado" y sus tests.
4. **P3:** fuente local, `CachePolicy` (vigencia y ETag), `ConnectionMonitor` y `ConnectivityCubit`, franja, refrescar, y verificación de la recarga sin red en la web compilada.
5. **P4:** layouts por ancho (600, 840 y 1200 px), landscape, rutas con `#`, hover, teclado y ancho máximo.
6. **Identidad visual (D28, D30):** colores de tipo, color de cada Pokémon en tarjetas, cabecera y barras.
7. **Seguridad tardía (D18):** la CSP, si resultó costosa.
8. **E2E:** nivel 2; el nivel 3 solo si a las 13:00 el resto está listo.
9. **Entrega:** mediciones de los criterios de éxito, README con las 9 respuestas y prueba en dispositivos.
10. **Low Priority:** cada ítem con su grill, solo si queda tiempo.

**Proceso (D29):** cada tarea la implementa un agente Haiku y cada PR lo revisa un agente Sonnet. Los PRs son de menos de 400 líneas, en GitHub, y el alcance se congela a las 13:00. El orden de recorte está en D29.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Que `hive_ce` en web (IndexedDB) se comporte distinto | Probarlo en Chrome apenas exista la fuente local, antes de construir encima. |
| Que la CSP choque con lo que necesita Flutter web (estilos inline, wasm) | Ajustarla con la consola abierta; si se complica, va al paso 6 (D18). |
| Que el motor web pida fuentes a `fonts.gstatic.com` | Se verifica en esta fase (ver research.md); si pasa, se redirige el respaldo de fuentes a la app. |
| El tiempo | El nivel 3 de E2E y Low Priority tienen un corte explícito. El orden de entrega deja algo entregable después de cada paso. |

## Project Structure

### Documentation (this feature)

```text
specs/001-pokedex-list-detail-offline/
├── plan.md              # este archivo
├── research.md          # Fase 0: decisiones y datos verificados
├── data-model.md        # Fase 1: entidades, validaciones y estados
├── quickstart.md        # Fase 1: cómo correr y validar de punta a punta
├── contracts/           # Fase 1: PokéAPI, repositorio, almacenamiento local, rutas y UI
├── checklists/          # calidad de la spec
└── tasks.md             # Fase 2 (/speckit-tasks; no lo crea este comando)
```

### Source Code (repository root)

```text
lib/
├── main.dart                         # arranque: Hive, flag E2E (semántica), runApp
├── app/
│   ├── app.dart                      # MaterialApp.router, tema, delegados de l10n
│   ├── bootstrap.dart                # armado de dependencias con RepositoryProvider (D25)
│   ├── router.dart                   # go_router: / y /pokemon/:id, validación del id
│   ├── theme.dart                    # Material 3 fidelity, semilla #E21C25, claro y oscuro (D28)
│   ├── type_colors.dart              # ThemeExtension con los 18 colores de tipo (D28)
│   ├── pokemon_color_cache.dart      # mapa id → color, provisto en la raíz (D30)
│   └── connectivity/
│       ├── connectivity_cubit.dart   # online / offline / restored
│       └── connection_banner.dart    # franja del aviso
├── core/
│   ├── network/                      # fábrica de dio, interceptor de estado de red, log de red (debug)
│   ├── cache/                        # CacheEntry, CachePolicy (vigencia, ETag)
│   ├── color/                        # colorPredominante (pura), onColorFor (contraste AA) (D30)
│   ├── connectivity/                 # ConnectionMonitor (connectivity_plus + interceptor)
│   ├── errors/                       # NetworkFailure, NotFoundFailure, UnexpectedFailure
│   ├── layout/                       # cortes de 600, 840 y 1200 px (D6)
│   └── format/                       # número #025, unidades es-AR, antigüedad relativa
├── features/pokedex/
│   ├── domain/                       # PokemonSummary, PokemonPage, PokemonDetail, Resource, PokemonRepository
│   ├── data/
│   │   ├── remote/                   # PokeApiRemoteDataSource
│   │   ├── local/                    # PokemonLocalDataSource (hive_ce)
│   │   ├── dto/                      # DTOs y mappers con recorte
│   │   ├── sprite_urls.dart          # URLs de imágenes a partir del id
│   │   └── pokemon_repository_impl.dart
│   └── presentation/
│       ├── list/                     # PokemonListCubit, estados, página, widgets
│       ├── detail/                   # PokemonDetailCubit, estados, página, widgets
│       └── widgets/                  # PokemonImage, esqueletos, estados de error y vacío
└── l10n/
    └── app_es.arb                    # textos (gen-l10n genera AppLocalizations acá)

assets/fonts/                         # Roboto (D15)
web/index.html                        # CSP con <meta> (D18)
.githooks/pre-commit                  # gitleaks (D18)
tool/build_web.sh                     # build web release sin CDN (D3)

test/                                 # espejo de lib/
├── fixtures/                         # JSON reales de la PokéAPI
├── helpers/                          # utilidades de test (lectura de fixtures)
├── core/ …
└── features/pokedex/{domain,data,presentation}/ …

e2e/                                  # D19: Node 22 + TypeScript + Playwright
├── casos/                            # CU-001 a CU-010 en Markdown
├── level2/                           # specs deterministas
├── agent/                            # runner del nivel 3
└── out/                              # videos y report.html (ignorado)
```

**Structure Decision**: un solo proyecto Flutter, organizado por feature y con capas, como fija la constitución (II). El harness E2E vive aparte, en `e2e/`, con su propio `package.json`, para no mezclar dependencias de Node con la app.

## Complexity Tracking

Sin violaciones de la constitución.
