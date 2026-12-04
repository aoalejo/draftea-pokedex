---
description: "Tareas de implementación: Pokédex con listado paginado, detalle y offline"
---

# Tasks: Pokédex con listado paginado, detalle y offline

**Input**: documentos de diseño en `specs/001-pokedex-list-detail-offline/`: [spec.md](spec.md), [plan.md](plan.md), [data-model.md](data-model.md), [contracts/](contracts/), [research.md](research.md) y [quickstart.md](quickstart.md). Decisiones en [`docs/DECISIONS.md`](../../docs/DECISIONS.md) (D1 a D30).

**Tests**: obligatorios por la constitución (VI) y por D24: Cubits con `bloc_test`, repositorio, DTOs, widget tests de estados y goldens básicos.

**Organización**: por historia de usuario (US1 a US4), más las fases de identidad visual, seguridad, E2E, entrega y Low Priority, en el orden de D29.

## Convenciones para el agente que implementa (Haiku) y el que revisa (Sonnet)

- **Cada tarea es una ficha.** Tiene caso de uso, definición de éxito, archivos y tamaño estimado. Si algo no está en la ficha, la fuente es el documento citado en "Refs". No inventes comportamiento: si falta un dato, frená y preguntá.
- **Comandos:** siempre con FVM. `fvm flutter pub get`, `fvm flutter analyze`, `fvm flutter test`, `fvm dart format .`.
- **Definición de hecho de cada tarea:**
  - `fvm flutter analyze` sin issues.
  - `fvm flutter test` en verde.
  - Tests nuevos para lo nuevo.
  - **Probado en una plataforma (constitución):** si la tarea toca UI, se corre la app (`fvm flutter run -d chrome` o un dispositivo) antes de abrir el PR, y el PR dice dónde se probó. Las tareas de lógica pura quedan probadas con sus tests.
  - **Un commit por tarea** con el mensaje de la ficha (Conventional Commits, en inglés) y la línea `Co-Authored-By` del agente.
- **Reglas de la constitución:**
  - `domain` no importa Flutter, `dio` ni `hive`.
  - Los Cubits dependen de `PokemonRepository` (interfaz).
  - Las dependencias van por constructor (sin `get_it`, D25).
  - Los estados son sellados y comparables (D23).
  - Ningún texto de la interfaz va en el código: todo sale de `lib/l10n/app_es.arb` (FR-035).
  - Sin `print` ni código comentado.
- **Tests:**
  - Espejan `lib/` en `test/`, sin red real.
  - Los fixtures JSON reales están en `test/fixtures/`.
  - Los dobles de prueba se hacen con `mocktail`.
  - Las pantallas separan una **vista pura** (recibe estado y callbacks) del contenedor con `BlocBuilder`, para poder testearlas y armar goldens (D24).
- **PRs (D29):**
  - Rama `pr/NN-slug` desde `001-pokedex-list-detail-offline`. El PR va contra esa misma rama y se mergea con merge commit.
  - Objetivo: menos de 400 líneas, contando agregadas más borradas; hay margen hasta 499 antes de partir. No cuentan los archivos generados por herramientas (`lib/l10n/app_localizations*.dart`, `*.g.dart`, `*.freezed.dart`, `*.mocks.dart`, `ios/Podfile`), `pubspec.lock`, `package-lock.json`, `test/fixtures/**`, `**/goldens/*.png` ni los textos de licencia de terceros (`**/LICENSE*`). Para medir:
    ```bash
    git diff --numstat origin/001-pokedex-list-detail-offline...HEAD -- . ':!pubspec.lock' ':!lib/l10n/app_localizations*.dart' ':!**/*.g.dart' ':!**/*.freezed.dart' ':!**/*.mocks.dart' ':!test/fixtures/**' ':!**/goldens/*.png' ':!**/LICENSE*' ':!ios/Podfile' ':!**/package-lock.json' | awk '{s+=$1+$2} END {print s}'
    ```
  - **Si da 500 o más,** partí en el límite entre tareas sin preguntar: guardá la rama completa en `backup/pr-NN-original` (local, sin push), rehacé `pr/NN-slug` desde la base con `git switch -C` y `git cherry-pick` de las primeras tareas que entren, y abrí el PR con esas. Las demás quedan para un `PR-NNb` que el coordinador lanza después del merge. Si una sola tarea llega a 500, frená y reportá.
  - **Al terminar cada tarea,** marcala en este archivo con `- [x]`, con x minúscula: algunos visores no cuentan la mayúscula.
  - Sonnet revisa con `gh pr diff` contra la definición de éxito de cada ficha y contra la constitución, y deja su revisión como comentario. Hay hasta 2 vueltas de cambios; si no converge, toma el PR el agente principal.
  - **Al mergear cada PR,** el agente principal anota en `docs/AI_USAGE.md` (etapa de implementación) qué rechazó o corrigió la revisión y cualquier error del agente que se haya detectado.
- **Formato:**
  - `[P]`: se puede hacer en paralelo con las otras tareas `[P]` de la misma fase (archivos distintos, sin dependencias pendientes).
  - `[USn]`: la historia de usuario.
  - `(PR-NN)`: el PR al que pertenece la tarea.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: dependencias, lints, l10n, fuentes y hook de secretos. Es todo el PR-01.

- [x] T001 Agregar las dependencias de la tabla de plan.md en `pubspec.yaml` (PR-01)
  - **Caso de uso:** el resto de las tareas necesita los paquetes fijados para Flutter 3.35.7.
  - **Éxito:**
    - `fvm flutter pub get` sin errores y con las versiones de [plan.md › Primary Dependencies](plan.md#technical-context).
    - `flutter: generate: true`.
    - Las fuentes NO se declaran acá: las declara T002, junto con los archivos.
  - **Archivos:** `pubspec.yaml` (y `pubspec.lock`, generado).
  - **Tamaño:** ~35 líneas · **Refs:** D11–D20, D15 · **Commit:** `chore(deps): add state, network, storage, routing and l10n packages`

- [x] T002 Copiar Roboto del SDK a `assets/fonts/` y declararla en `pubspec.yaml` (PR-01)
  - **Caso de uso:** la web no debe pedirle fuentes a `fonts.gstatic.com` al iniciar (FR-033, D15).
  - **Éxito:**
    - `assets/fonts/Roboto-Regular.ttf`, `Roboto-Medium.ttf` y `Roboto-Bold.ttf`, copiados de `~/fvm/versions/3.35.7/bin/cache/artifacts/material_fonts/`.
    - `assets/fonts/LICENSE.txt` con la licencia Apache 2.0 de Roboto.
    - En `pubspec.yaml`, la familia `Roboto` con los pesos 400, 500 y 700 apuntando a esos archivos; `fvm flutter pub get` sin errores.
  - **Archivos:** `assets/fonts/*`, `pubspec.yaml`.
  - **Depende de:** T001 (los dos tocan `pubspec.yaml`).
  - **Tamaño:** ~15 líneas (binarios excluidos) · **Refs:** research.md (Roboto en el SDK) · **Commit:** `chore(fonts): bundle Roboto from the Flutter SDK`

- [x] T003 [P] Endurecer los lints en `analysis_options.yaml` (PR-01)
  - **Caso de uso:** detectar errores temprano y cumplir "sin print".
  - **Éxito:**
    - Además de `flutter_lints`, activa `avoid_print`, `prefer_const_constructors`, `prefer_final_locals`, `always_declare_return_types`, `require_trailing_commas` y `directives_ordering`.
    - Excluye `lib/l10n/app_localizations*.dart`.
    - `analyze` limpio.
  - **Archivos:** `analysis_options.yaml`.
  - **Tamaño:** ~20 líneas · **Refs:** constitución VII · **Commit:** `chore(lint): enable stricter analysis rules`

- [x] T004 [P] Configurar `gen-l10n` con `l10n.yaml` y `lib/l10n/app_es.arb` (PR-01)
  - **Caso de uso:** todos los textos de la interfaz salen de un ARB (FR-035, D17).
  - **Éxito:**
    - `l10n.yaml` con `arb-dir: lib/l10n`, `template-arb-file: app_es.arb` y `output-localization-file: app_localizations.dart`.
    - El ARB tiene las claves: `appTitle` ("Pokédex"), `retry`, `refresh`, `update`, `goToList`, `endOfList`, `loadMoreFailed`, `loadMoreOffline`, `emptyTitle`, `errorNoConnectionTitle`, `errorNoConnectionBody`, `errorUnexpectedTitle`, `errorUnexpectedBody`, `notFoundTitle`, `notFoundBody`, `offlineBanner` (con placeholder `age`), `connectionRestored`, `sectionData`, `sectionStats`, `sectionAbilities`, `height`, `weight`, `hiddenAbility`, `pokemonSemanticLabel` (placeholders `name` y `number`), los 6 nombres de estadísticas en español ("PS", "Ataque", "Defensa", "Ataque Especial", "Defensa Especial", "Velocidad"), los 18 tipos en español y las claves de antigüedad (`ageJustNow`, `ageMinutes`, `ageHours`, `ageYesterday`, `ageDays`, con plurales ICU).
    - Los textos salen de `contracts/ui.md` y de `docs/mockups/v4-estados.html`.
    - `fvm flutter gen-l10n` genera sin errores.
  - **Archivos:** `l10n.yaml`, `lib/l10n/app_es.arb` (más los generados).
  - **Tamaño:** ~110 líneas · **Refs:** D17, contracts/ui.md, GLOSSARY.md · **Commit:** `feat(l10n): add Spanish ARB and gen-l10n config`

- [x] T005 [P] Agregar el hook de pre-commit con gitleaks en `.githooks/pre-commit` (PR-01)
  - **Caso de uso:** evitar commitear secretos, como la clave de `e2e/.env` (D18).
  - **Éxito:**
    - El script es ejecutable y corre `gitleaks git --staged --no-banner .` (bloquea si encuentra algo).
    - Si `gitleaks` no está instalado, imprime un aviso y no bloquea.
    - El README de la tarea T062 va a citar `git config core.hooksPath .githooks`.
  - **Archivos:** `.githooks/pre-commit`.
  - **Tamaño:** ~25 líneas · **Refs:** D18 · **Commit:** `chore(security): add gitleaks pre-commit hook`

- [x] T006 Reemplazar la app de ejemplo por una base con l10n en `lib/main.dart` (PR-01)
  - **Caso de uso:** arrancar sin el contador de ejemplo y con español como único idioma.
  - **Éxito:**
    - `main.dart` corre una app mínima con `AppLocalizations.delegate` y los delegados de Material, locale `es`, que muestra `appTitle`.
    - Se borra `test/widget_test.dart` y se agrega `test/app_smoke_test.dart`, que verifica que se ve "Pokédex".
  - **Archivos:** `lib/main.dart`, `test/app_smoke_test.dart`, `test/widget_test.dart` (se borra).
  - **Tamaño:** ~50 líneas · **Refs:** FR-035 · **Commit:** `chore(app): replace counter template with localized shell`

**Checkpoint**: PR-01 mergeado. Después, PR-02, PR-03, PR-04 y PR-22 se pueden hacer en paralelo.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: dominio, errores, formato, red e ids. Bloquea las historias.

- [x] T007 [P] Crear los errores tipados en `lib/core/errors/failures.dart` (PR-02)
  - **Caso de uso:** la UI tiene que distinguir "sin conexión", "no encontrado" y "algo salió mal" (FR-026).
  - **Éxito:** `sealed class Failure` con `NetworkFailure`, `NotFoundFailure` y `UnexpectedFailure` (comparables con Equatable), y un test de igualdad.
  - **Archivos:** `lib/core/errors/failures.dart`, `test/core/errors/failures_test.dart`.
  - **Tamaño:** ~50 líneas · **Refs:** data-model.md › Errores tipados · **Commit:** `feat(core): add typed failures`

- [x] T008 [P] Crear las entidades del dominio en `lib/features/pokedex/domain/entities/` (PR-02)
  - **Caso de uso:** representar en Dart puro lo que muestran el listado y el detalle.
  - **Éxito:**
    - Entidades: `PokemonSummary`, `PokemonPage`, `PokemonDetail`, `BaseStat` y `StatKind` (6 valores, en orden), `Ability`, y `PokemonType` (18 más `unknown`, con `fromSlug`).
    - Respetan [data-model.md](data-model.md): `PokemonSummary.id`, `PokemonSummary.name`, `PokemonPage.offset`, `PokemonPage.items`, `PokemonPage.hasMore`, `PokemonDetail.id`, `PokemonDetail.name`, `PokemonDetail.types`, `PokemonDetail.heightDecimeters`, `PokemonDetail.weightHectograms`, `PokemonDetail.stats`, `PokemonDetail.abilities` y `BaseStat.value`.
    - Getters `heightMeters` y `weightKilograms`.
    - Sin imports de Flutter.
    - Tests de igualdad, de los getters y de `PokemonType.fromSlug('desconocido') == unknown`.
  - **Archivos:** `lib/features/pokedex/domain/entities/{pokemon_summary,pokemon_page,pokemon_detail,pokemon_type}.dart` y los tests espejo.
  - **Tamaño:** ~140 líneas · **Refs:** data-model.md › Dominio · **Commit:** `feat(domain): add pokemon entities`

- [x] T009 Definir `Resource<T>` y la interfaz `PokemonRepository` en `lib/features/pokedex/domain/` (PR-02)
  - **Caso de uso:** los Cubits consumen streams de lo guardado y de lo remoto sin conocer la vigencia (D22).
  - **Éxito:**
    - `sealed class Resource<T>`: `ResourceData(value, source, fetchedAt)` con `DataSource { cache, network }`, y `ResourceFailure(failure, cached)`.
    - `abstract interface class PokemonRepository` con `watchPage(int offset, {bool forceRefresh})` y `watchDetail(int id, {bool forceRefresh})`, exactamente como en [contracts/repository.md](contracts/repository.md) (opción A).
    - Un test de igualdad de `Resource`.
  - **Archivos:** `lib/features/pokedex/domain/resource.dart`, `lib/features/pokedex/domain/pokemon_repository.dart` y sus tests.
  - **Tamaño:** ~50 líneas · **Refs:** D22, contracts/repository.md · **Commit:** `feat(domain): add resource type and repository contract`
  - **Depende de:** T007 y T008.

- [x] T010 [P] Formatear número, nombre y unidades en `lib/core/format/pokemon_format.dart` (PR-03)
  - **Caso de uso:** mostrar `#025`, "Mr Mime", "0,4 m" y "6,0 kg" (FR-002, FR-010).
  - **Éxito:**
    - `formatNumber(25) == '#025'` y `formatNumber(1025) == '#1025'`.
    - `displayName('mr-mime') == 'Mr Mime'` y `displayName('nidoran-f') == 'Nidoran F'`.
    - `formatHeight(4) == '0,4 m'` y `formatWeight(60) == '6,0 kg'`, con `intl` `NumberFormat` para `es_AR` y un decimal.
    - Tests de cada caso.
  - **Archivos:** `lib/core/format/pokemon_format.dart` y su test.
  - **Tamaño:** ~90 líneas · **Refs:** D6 (unidades), data-model.md `PokemonSummary.name`, `PokemonDetail.heightDecimeters`, `PokemonDetail.weightHectograms` · **Commit:** `feat(core): add number, name and unit formatting`

- [x] T011 [P] Calcular la antigüedad relativa en `lib/core/format/relative_age.dart` (PR-03)
  - **Caso de uso:** el aviso dice "datos descargados hace 3 horas" (FR-015).
  - **Éxito:**
    - `String relativeAge(DateTime fetchedAt, DateTime now, AppLocalizations l10n)` devuelve:
      - "recién" si pasó menos de 1 minuto;
      - "hace N minutos" o "hace N horas";
      - "ayer";
      - "hace N días" hasta 7 días;
      - la fecha `d/M/yyyy` de 8 días en adelante.
    - El reloj se inyecta.
    - Hay tests de cada umbral, con `lookupAppLocalizations(const Locale('es'))`.
  - **Archivos:** `lib/core/format/relative_age.dart` y su test.
  - **Tamaño:** ~110 líneas · **Refs:** D6 (escala de antigüedad), T004 · **Commit:** `feat(core): add relative age formatting`

- [x] T012 [P] Crear la fábrica de `dio` en `lib/core/network/dio_factory.dart` (PR-04)
  - **Caso de uso:** un único cliente HTTP con los timeouts de D6.
  - **Éxito:**
    - `createDio()` con `baseUrl https://pokeapi.co/api/v2/`, `connectTimeout` de 10 s, `receiveTimeout` de 15 s y `validateStatus` que acepta 2xx y 304.
    - Recibe una lista de interceptores por parámetro.
    - Tests de configuración y de que un 304 no lanza.
  - **Archivos:** `lib/core/network/dio_factory.dart` y su test.
  - **Tamaño:** ~70 líneas · **Refs:** D12, contracts/pokeapi.md › Timeouts · **Commit:** `feat(core): add configured dio factory`

- [x] T013 [P] Agregar el log de red (solo debug) en `lib/core/network/network_log_interceptor.dart` (PR-04)
  - **Caso de uso:** medir bytes y 304 para los números del README (SC-002, SC-003) sin loguear en release (D18).
  - **Éxito:**
    - El interceptor registra método, ruta, status y bytes del cuerpo con `debugPrint`, solo si `kDebugMode`.
    - Lleva contadores acumulados consultables (`totalBytes`, `notModifiedCount`).
    - Un test verifica los contadores con un adapter falso.
  - **Archivos:** `lib/core/network/network_log_interceptor.dart` y su test.
  - **Tamaño:** ~60 líneas · **Refs:** D12, D18 · **Commit:** `feat(core): add debug network log interceptor`

- [x] T014 [P] Extraer ids y armar las URLs de imagen en `lib/features/pokedex/data/` (PR-04)
  - **Caso de uso:** el listado no hace consultas por ítem: el id sale de la URL y la imagen se arma con el id (FR-006).
  - **Éxito:**
    - `int? pokemonIdFromUrl(String url)` usa la regex `^https://pokeapi\.co/api/v2/pokemon/(\d+)/$` y devuelve `null` si no matchea o si el id queda fuera de 1..1025 (data-model.md › Validaciones, `PokemonSummary.id`).
    - `spriteUrl(id)` y `artworkUrl(id)` según [contracts/pokeapi.md](contracts/pokeapi.md) (`PokemonSummary.spriteUrl`, `PokemonDetail.artworkUrl`).
    - Tests con URLs válidas, sin barra final, con texto y con el #10001.
  - **Archivos:** `lib/features/pokedex/data/pokemon_id.dart`, `lib/features/pokedex/data/sprite_urls.dart` y sus tests.
  - **Tamaño:** ~70 líneas · **Refs:** D9, FR-006 · **Commit:** `feat(data): extract ids and build sprite urls`

- [x] T015 [P] Descargar los fixtures reales de la PokéAPI a `test/fixtures/` (PR-04)
  - **Caso de uso:** probar DTOs y repositorio con respuestas reales, sin red.
  - **Éxito:**
    - Con `curl`, guardar `pokemon_page_offset0_limit30.json` (`/pokemon?offset=0&limit=30`), `pokemon_page_offset1020_limit5.json`, `pokemon_25.json`, `pokemon_6.json` y `pokemon_1.json`.
    - Un `test/fixtures/README.md` dice de dónde sale cada uno, con la fecha.
    - Un helper `test/helpers/fixture.dart` con `String fixture(String name)`.
  - **Archivos:** `test/fixtures/*`, `test/helpers/fixture.dart`.
  - **Tamaño:** ~20 líneas (los JSON no cuentan) · **Refs:** CLAUDE.md › Calidad · **Commit:** `test(fixtures): add real PokeAPI responses`

**Checkpoint**: la base está lista y las historias pueden empezar.

---

## Phase 3: User Story 1 - Explorar la Pokédex con conexión (Priority: P1) 🎯 MVP

**Goal**: listado paginado de 30 en 30 hasta el #1025, con tarjetas y los estados de carga, error, vacío y final.

**Independent Test**: con red, abrir la app, ver 30 tarjetas y bajar hasta que carguen 2 páginas más. Con el servicio caído, ver el error y el reintento (quickstart V1 a V4).

- [x] T016 [US1] Parsear la página del listado en `lib/features/pokedex/data/dto/pokemon_page_dto.dart` (PR-05)
  - **Caso de uso:** convertir `results[]` en `PokemonSummary` y guardar solo lo que se muestra (FR-013).
  - **Éxito:**
    - `PokemonPageDto.fromApi(json, offset)` descarta los resultados sin id válido (T014) y arma `PokemonPage` con `PokemonPage.hasMore = offset + items.length < 1025` (data-model.md `PokemonPage.hasMore`, `PokemonPage.items`).
    - Cada `PokemonSummary` lleva `PokemonSummary.spriteUrl` armado con `spriteUrl(id)` de T014 (data-model.md `PokemonSummary.spriteUrl`).
    - `toCacheJson` y `fromCacheJson` siguen el payload de [contracts/local-storage.md](contracts/local-storage.md).
    - Tests con los dos fixtures de página: 30 ítems, `hasMore` verdadero; 5 ítems (1021 a 1025), `hasMore` falso.
  - **Archivos:** `lib/features/pokedex/data/dto/pokemon_page_dto.dart` y su test.
  - **Tamaño:** ~110 líneas · **Refs:** contracts/pokeapi.md, data-model.md › Campos consumidos · **Commit:** `feat(data): parse pokemon list pages`

- [x] T017 [US1] Pedir páginas a la API en `lib/features/pokedex/data/remote/pokeapi_remote_data_source.dart` (PR-05)
  - **Caso de uso:** traer una página sin pasarse del #1025 (D9).
  - **Éxito:**
    - `fetchPage(int offset)` pide `pokemon?offset=…&limit=min(30, 1025 − offset)` (data-model.md `PokemonPage.offset`).
    - Devuelve un `RemotePage(page, maxAgeSeconds, etag)`, con `maxAge` leído de `Cache-Control` (86400 si falta).
    - Mapea los errores así: sin red o timeout a `NetworkFailure`, 404 a `NotFoundFailure`, el resto a `UnexpectedFailure`.
    - Tests con un adapter falso de `dio`: limit correcto en offset 0 y 1020, los tres errores y `maxAge`.
  - **Archivos:** `lib/features/pokedex/data/remote/pokeapi_remote_data_source.dart` y su test.
  - **Tamaño:** ~130 líneas · **Refs:** contracts/pokeapi.md › Endpoints y Respuestas · **Commit:** `feat(data): fetch pokemon pages from PokeAPI`

- [x] T018 [US1] Implementar `watchPage` solo online en `lib/features/pokedex/data/pokemon_repository_impl.dart` (PR-06)
  - **Caso de uso:** el Cubit recibe la página como stream, aunque todavía no haya caché.
  - **Éxito:**
    - `watchPage(offset)` emite `ResourceData(source: network)` o `ResourceFailure`, y cierra.
    - Dos llamadas simultáneas al mismo offset hacen **un solo** pedido (FR-005).
    - `watchDetail` lanza `UnimplementedError` hasta T028.
    - Tests: éxito, falla y pedidos duplicados.
  - **Archivos:** `lib/features/pokedex/data/pokemon_repository_impl.dart` y su test.
  - **Tamaño:** ~120 líneas · **Refs:** D22, contracts/repository.md · **Commit:** `feat(data): add online pokemon repository with request dedupe`

- [x] T019 [US1] Crear `PokemonListCubit` y sus estados en `lib/features/pokedex/presentation/list/` (PR-06)
  - **Caso de uso:** paginar, cargar más al llegar al ítem 20 de cada 30 y mostrar los estados de FR-007.
  - **Éxito:**
    - Estados sellados (D23): `ListLoading`, `ListLoaded(items, hasMore, loadMore: LoadMoreStatus {idle, loading, failed}, loadMoreFailure, oldestFetchedAt, isRefreshing)`, `ListEmpty` y `ListError(failure)`.
    - Métodos:
      - `load()`.
      - `onItemVisible(int index)`: pide la página siguiente si `index >= items.length - 10`, `hasMore` es verdadero y no hay una carga en curso.
      - `retryLoadMore()` y `retry()`.
    - `bloc_test` para: carga inicial, vacío, error y reintento, cargar más, falla al cargar más sin perder ítems, sin pedidos duplicados y fin de lista.
  - **Archivos:** `lib/features/pokedex/presentation/list/pokemon_list_state.dart`, `pokemon_list_cubit.dart` y sus tests.
  - **Tamaño:** ~210 líneas · **Refs:** FR-003 a FR-007, data-model.md › Transiciones (D23) · **Commit:** `feat(list): add paginated list cubit`

- [x] T020 [P] [US1] Crear el widget de imagen en `lib/features/pokedex/presentation/widgets/pokemon_image.dart` (PR-07)
  - **Caso de uso:** imagen de tamaño fijo, con un reemplazo mientras carga y otro si falla (FR-008, D16).
  - **Éxito:**
    - `PokemonImage(url, size, semanticLabel)` usa `CachedNetworkImage` en mobile e `Image.network` en web (`kIsWeb`).
    - El widget de carga y el de error son inyectables (parámetros opcionales), para los tests y los goldens.
    - Widget test: muestra el reemplazo si la carga falla.
  - **Archivos:** `pokemon_image.dart` y su test.
  - **Tamaño:** ~80 líneas · **Refs:** D16, contracts/ui.md · **Commit:** `feat(ui): add sized pokemon image with placeholders`

- [x] T021 [P] [US1] Crear la tarjeta del listado en `lib/features/pokedex/presentation/list/widgets/pokemon_card.dart` (PR-07)
  - **Caso de uso:** cada Pokémon es una tarjeta elevada (V1 B), con el sprite en un círculo blanco de borde rojo y el número grande de fondo (FR-037, todavía sin color de acento).
  - **Éxito:**
    - `PokemonCard(summary, onTap, tint)`, donde `tint` es un `Color?` que por ahora queda en `null`.
    - Muestra `formatNumber` y `displayName` (T010).
    - El número de fondo va en grande, en blanco semitransparente.
    - La etiqueta semántica es `pokemonSemanticLabel` ("Pikachu, número 25", FR-028).
    - Widget test de textos y etiqueta.
  - **Archivos:** `pokemon_card.dart` y su test.
  - **Tamaño:** ~100 líneas · **Refs:** D27 V1, D28, contracts/ui.md › Identidad visual · **Commit:** `feat(list): add pokemon card`

- [x] T022 [P] [US1] Crear las vistas de estado del listado en `lib/features/pokedex/presentation/list/widgets/list_status_views.dart` (PR-07)
  - **Caso de uso:** carga inicial, error, vacío, final y falla al cargar más, con los textos del ARB (FR-007, FR-032).
  - **Éxito:**
    - Widgets: `ListSkeleton`, `ListErrorView(failure, onRetry)`, `ListEmptyView`, `EndOfListFooter`, `LoadMoreFailedFooter(failure, onRetry)` y `LoadingMoreBar` (un `LinearProgressIndicator` de 3 px, D27 V4).
    - El pulso del esqueleto va de opacidad 1 a 0,45 en un ciclo de 1,4 s, como en el mockup.
    - Con `MediaQuery.disableAnimations`, el esqueleto queda en opacidad 1 y la barra queda estática (determinada, al 100 %) (FR-032).
    - `LoadMoreFailedFooter` muestra `loadMoreOffline` ("Sin conexión: no se pueden cargar más") si la falla es `NetworkFailure`, y `loadMoreFailed` si es otra (US3-2, FR-026).
    - Textos y forma como en `docs/mockups/v4-estados.html`.
    - Widget tests de cada uno, incluido el modo con reducir movimiento.
  - **Archivos:** `list_status_views.dart` y su test.
  - **Tamaño:** ~160 líneas · **Refs:** D27 V4, contracts/ui.md › Estados · **Commit:** `feat(list): add loading, error, empty and end states`

- [x] T023 [US1] Armar la página del listado en `lib/features/pokedex/presentation/list/pokemon_list_page.dart` (PR-08)
  - **Caso de uso:** ver el listado en una columna con scroll infinito (FR-001 a FR-003).
  - **Éxito:**
    - `PokemonListView` es pura: recibe `PokemonListState`, `onItemVisible`, `onRetry`, `onRetryLoadMore` y `onOpen`.
    - `PokemonListPage` es el contenedor con `BlocProvider` y `BlocBuilder`.
    - La vista llama a `onItemVisible(index)` en el `itemBuilder`. Si lo cargado no llena la pantalla, el `ScrollController` pide la página siguiente después de cada carga (FR-003).
    - `LoadingMoreBar` va al pie, sobre el contenido, mientras `loadMore == loading`.
  - **Archivos:** `pokemon_list_page.dart`.
  - **Tamaño:** ~150 líneas · **Refs:** FR-003, D24 (vista pura) · **Commit:** `feat(list): add list page with infinite scroll`

- [x] T024 [US1] Armar las dependencias, el router y la app en `lib/app/` (PR-08)
  - **Caso de uso:** la app arranca en el listado, con las dependencias inyectadas (D25).
  - **Éxito:**
    - `bootstrap.dart` crea `dio` (T012, con el log de red en debug), la fuente remota y `PokemonRepositoryImpl`, y los provee con `RepositoryProvider`.
    - `router.dart` usa `go_router` con `/` y la estrategia de URL por defecto, con `#` (D13).
    - `app.dart` usa `MaterialApp.router` con los delegados de l10n.
    - `main.dart` llama al bootstrap.
    - El bootstrap llama a `initializeDateFormatting('es_AR')` (de `package:intl/date_symbol_data_local.dart`) antes de `runApp`, porque `relative_age` usa `DateFormat('d/M/yyyy', 'es_AR')` (T011).
    - `flutter run -d chrome` muestra el listado real.
  - **Archivos:** `lib/app/bootstrap.dart`, `lib/app/router.dart`, `lib/app/app.dart`, `lib/main.dart`.
  - **Tamaño:** ~140 líneas · **Refs:** D13, D25, plan.md › Project Structure · **Commit:** `feat(app): wire dependencies, router and list route`

- [x] T025 [US1] Escribir los widget tests de los estados del listado en `test/features/pokedex/presentation/list/pokemon_list_page_test.dart` (PR-09)
  - **Caso de uso:** el test de estados que exige la constitución (VI).
  - **Éxito:**
    - Con un `PokemonRepository` falso, el test recorre: cargando, después la lista; cargando, error, reintentar y la lista; vacío; fin de lista; y falla al cargar más con el reintento al pie.
    - Las imágenes se inyectan para no usar la red.
  - **Archivos:** el test indicado.
  - **Tamaño:** ~170 líneas · **Refs:** constitución VI, US1 escenarios 1 a 7 · **Commit:** `test(list): cover list page states`

- [x] T026 [US1] Agregar los goldens del listado en `test/goldens/list_golden_test.dart` (PR-09)
  - **Caso de uso:** detectar cambios de diseño sin querer (D24).
  - **Éxito:**
    - `matchesGoldenFile` para listado vacío, con datos y con error, en 390 × 844 y 1280 × 800.
    - Sin cargar la fuente real; imagen inyectada (el reemplazo); reloj fijo.
    - Los PNG van en `test/goldens/goldens/`.
    - Corren con `fvm flutter test test/goldens`.
  - **Archivos:** el test indicado y los PNG.
  - **Tamaño:** ~110 líneas (los PNG no cuentan) · **Refs:** D24 · **Commit:** `test(goldens): add list goldens`

**Checkpoint**: MVP. El listado online funciona y está probado (quickstart V1 a V4).

---

## Phase 4: User Story 2 - Ver el detalle de un Pokémon (Priority: P2)

**Goal**: el detalle con imagen, tipos, altura, peso, estadísticas y habilidades, más "no encontrado" para ids inválidos.

**Independent Test**: tocar Pikachu y comparar los datos con la API. `/#/pokemon/abc` muestra "no encontrado" sin consultar (quickstart V5 y V6).

- [x] T027 [P] [US2] Parsear el detalle en `lib/features/pokedex/data/dto/pokemon_detail_dto.dart` (PR-10)
  - **Caso de uso:** quedarse solo con lo que muestra la UI y validar el JSON (FR-010, FR-013).
  - **Éxito:**
    - `fromApi(json)` arma `PokemonDetail` según data-model.md:
      - `PokemonDetail.types`, ordenados por slot.
      - `PokemonDetail.stats`, las 6 estadísticas en el orden de `StatKind`.
      - `PokemonDetail.abilities`, ordenadas por slot y con `isHidden`.
      - `PokemonDetail.heightDecimeters` y `PokemonDetail.weightHectograms`.
      - `PokemonDetail.artworkUrl`, armado con `artworkUrl(id)` de T014.
    - Si falta un campo requerido, o no están las 6 estadísticas, lanza `FormatException` (que se mapea a `UnexpectedFailure`).
    - `toCacheJson` y `fromCacheJson` como en contracts/local-storage.md.
    - Tests con `pokemon_25.json`, `pokemon_6.json` (dos tipos) y `pokemon_1.json`, más un caso inválido.
  - **Archivos:** `pokemon_detail_dto.dart` y su test.
  - **Tamaño:** ~170 líneas · **Refs:** data-model.md › Validaciones, contracts/local-storage.md · **Commit:** `feat(data): parse and trim pokemon detail`

- [x] T028 [US2] Agregar `fetchDetail` y `watchDetail` solo online en `lib/features/pokedex/data/remote/pokeapi_remote_data_source.dart` y `lib/features/pokedex/data/pokemon_repository_impl.dart` (PR-10)
  - **Caso de uso:** traer el detalle solo cuando se abre (constitución V).
  - **Éxito:**
    - `fetchDetail(id)` en la fuente remota (`pokemon/{id}/`, con el mismo mapeo de errores que T017).
    - `watchDetail(id)` en el repositorio, sin repetir pedidos en curso.
    - Tests: éxito, 404 que da `NotFoundFailure`, JSON inválido que da `UnexpectedFailure` y pedidos duplicados.
  - **Archivos:** `pokeapi_remote_data_source.dart`, `pokemon_repository_impl.dart` y sus tests.
  - **Tamaño:** ~120 líneas · **Refs:** contracts/pokeapi.md, contracts/repository.md · **Commit:** `feat(data): fetch pokemon detail`

- [x] T029 [US2] Crear `PokemonDetailCubit` y sus estados en `lib/features/pokedex/presentation/detail/` (PR-11)
  - **Caso de uso:** mostrar el detalle con su vista previa mientras carga (US2-2) y los estados de FR-011.
  - **Éxito:**
    - Estados sellados: `DetailLoading(preview?)`, `DetailLoaded(detail, fetchedAt, isRefreshing)`, `DetailNotFound` y `DetailError(failure, preview?)`.
    - `load()` y `retry()`.
    - `bloc_test` de: cargando con vista previa, datos, no encontrado, error y reintento.
  - **Archivos:** `pokemon_detail_state.dart`, `pokemon_detail_cubit.dart` y sus tests.
  - **Tamaño:** ~170 líneas · **Refs:** data-model.md › Transiciones (D23) · **Commit:** `feat(detail): add detail cubit`

- [x] T030 [US2] Agregar la ruta del detalle y la pantalla "no encontrado" en `lib/app/router.dart` y `lib/features/pokedex/presentation/detail/not_found_page.dart` (PR-11)
  - **Caso de uso:** abrir `/#/pokemon/25`, y que un id inválido no llegue a consultarse (FR-023, FR-024).
  - **Éxito:**
    - `/pokemon/:id` valida el id con `^[1-9]\d{0,4}$` antes de crear el Cubit; si no cumple, muestra `NotFoundPage` (texto y botón "Ir al listado").
    - Desde el listado se navega con `context.push('/pokemon/$id', extra: summary)` para la vista previa.
    - Cualquier ruta desconocida lleva a `NotFoundPage`.
    - Tests del router: id válido, `abc`, `0` y una ruta desconocida, verificando con un repositorio falso que no hubo consulta.
  - **Archivos:** `router.dart`, `not_found_page.dart` y sus tests.
  - **Tamaño:** ~120 líneas · **Refs:** contracts/ui.md › Rutas, data-model.md › Validaciones · **Commit:** `feat(detail): add detail route with id validation`

- [x] T031 [P] [US2] Crear las secciones del detalle en `lib/features/pokedex/presentation/detail/widgets/` (PR-12)
  - **Caso de uso:** mostrar la cabecera, los datos, las estadísticas y las habilidades (FR-010, D27 V2 y V3).
  - **Éxito:**
    - `DetailHeader(detail|preview, color)`: la cabecera teñida con la imagen grande (T020), el número, el nombre y los tipos. Por ahora el color es `colorScheme.primaryContainer`.
    - `DetailFacts`: altura y peso, con T010.
    - `StatBars(stats, color)`: valor más barra proporcional a 255 (data-model.md `BaseStat.value`).
    - `AbilitiesSection`: marca la habilidad oculta.
    - `DetailSkeleton`: con pulso y reducir movimiento.
    - Widget tests de cada sección.
  - **Archivos:** `detail_header.dart`, `detail_facts.dart`, `stat_bars.dart`, `abilities_section.dart`, `detail_skeleton.dart` y sus tests.
  - **Tamaño:** ~220 líneas · **Refs:** contracts/ui.md, `docs/mockups/v2-detalle.html` · **Commit:** `feat(detail): add detail sections`

- [x] T032 [US2] Armar la página del detalle en `lib/features/pokedex/presentation/detail/pokemon_detail_page.dart` (PR-13)
  - **Caso de uso:** ver el detalle y volver al listado en la misma posición (FR-011, FR-012).
  - **Éxito:**
    - `PokemonDetailView` es pura y `PokemonDetailPage` es el contenedor.
    - Muestra los estados con la vista previa más esqueleto, el error con "Reintentar" y volver, y no encontrado.
    - Volver con `context.pop()` mantiene la posición del listado, porque la ruta `/` sigue montada.
    - Widget tests: cargando con vista previa y después datos; error y reintento; no encontrado.
  - **Archivos:** `pokemon_detail_page.dart` y su test.
  - **Tamaño:** ~170 líneas · **Refs:** US2 escenarios 1 a 4 · **Commit:** `feat(detail): add detail page`

- [x] T033 [US2] Agregar los goldens del detalle en `test/goldens/detail_golden_test.dart` (PR-13)
  - **Caso de uso:** fijar el diseño del detalle (D24).
  - **Éxito:** goldens de "detalle con datos" (fixture de Pikachu) y "no encontrado", en 390 y 1280, con las mismas reglas que T026.
  - **Archivos:** el test indicado y los PNG.
  - **Tamaño:** ~70 líneas · **Refs:** D24 · **Commit:** `test(goldens): add detail goldens`

**Checkpoint**: el listado y el detalle funcionan online (quickstart V1 a V6).

---

## Phase 5: User Story 3 - Usar la Pokédex sin conexión (Priority: P3)

**Goal**: caché con vigencia, revalidación, franja de conexión, refrescar y web offline al recargar.

**Independent Test**: ver 3 páginas y 2 detalles, cortar la red y reabrir; se ven con la franja (quickstart V7 a V12).

- [x] T034 [P] [US3] Crear la entrada de caché y la política de vigencia en `lib/core/cache/` (PR-14)
  - **Caso de uso:** decidir si algo guardado sigue vigente (D2, FR-017).
  - **Éxito:**
    - `CacheEntry` con `schemaVersion`, `fetchedAt`, `maxAgeSeconds`, `etag` y `payload`, más `toJson` y `fromJson` (data-model.md `CacheEntry.schemaVersion`, `CacheEntry.fetchedAt`, `CacheEntry.maxAgeSeconds`, `CacheEntry.etag`, `CacheEntry.payload`).
    - `CachePolicy.isFresh(entry, now)`.
    - `parseMaxAge(cacheControl)`: devuelve 86400 si falta o no se puede leer.
    - Tests de vigencia en el límite y de `parseMaxAge`.
  - **Archivos:** `lib/core/cache/cache_entry.dart`, `cache_policy.dart` y sus tests.
  - **Tamaño:** ~130 líneas · **Refs:** data-model.md › CacheEntry, contracts/local-storage.md · **Commit:** `feat(cache): add cache entry and freshness policy`

- [x] T035 [US3] Crear la fuente local con hive_ce en `lib/features/pokedex/data/local/pokemon_local_data_source.dart` (PR-14)
  - **Caso de uso:** guardar páginas y detalles, y descartar lo dañado (FR-013, FR-018).
  - **Éxito:**
    - Cajas `pokedex_pages_v1` (clave `offset:{n}`) y `pokedex_details_v1` (clave `id:{n}`), según contracts/local-storage.md.
    - `readPage`, `writePage`, `readDetail` y `writeDetail`.
    - Si una entrada no valida (`schemaVersion` distinto, campos faltantes o un JSON que no parsea), la lectura la borra y devuelve `null`.
    - Tests con Hive en un directorio temporal: leer y escribir, entrada dañada y versión vieja.
  - **Archivos:** `pokemon_local_data_source.dart` y su test.
  - **Depende de:** T034 (usa `CacheEntry`).
  - **Tamaño:** ~170 líneas · **Refs:** D11, ADR 0001, data-model.md › Validaciones · **Commit:** `feat(data): add hive local data source`

- [x] T036 [US3] Implementar el algoritmo de caché en `lib/features/pokedex/data/cached_resource_loader.dart` (PR-15)
  - **Caso de uso:** mostrar primero lo guardado, revalidar lo vencido y que siempre gane el remoto (D2, FR-014 a FR-017).
  - **Éxito:**
    - `CachedResourceLoader<T>.watch(key, {forceRefresh})` sigue exactamente los pasos 1 a 4 de [plan.md › Motor de caché](plan.md#motor-de-caché-d2-d12-fr-013-a-fr-019-fr-030) y la tabla de [contracts/repository.md](contracts/repository.md).
    - Tests de los escenarios de D24:
      - vigente, sin consultar;
      - vencido con 200;
      - vencido con 304;
      - sin red y con caché;
      - sin red y sin caché;
      - 404;
      - error;
      - caché dañada;
      - `forceRefresh` sobre algo vigente.
    - En la fuente local (T035), según D35:
      - `deletePage` y `deleteDetail`, para que el loader borre una entrada cuyo payload no parsea.
      - Cualquier error del almacenamiento (caja cerrada, IndexedDB) se absorbe: leer devuelve `null`, y escribir o borrar no hace nada; en debug se registra con `debugPrint`.
      - `PokemonLocalDataSource.disabled()`: una fuente sin cajas que no guarda nada, para cuando no se pueden abrir (T037).
  - **Archivos:** `cached_resource_loader.dart`, `pokemon_local_data_source.dart` y sus tests.
  - **Tamaño:** ~230 líneas · **Refs:** D2, D12, D22, D24 · **Commit:** `feat(data): add cache-then-network loader`

- [x] T037 [US3] Conectar el loader al repositorio y agregar el ETag en mobile, en `lib/features/pokedex/data/pokemon_repository_impl.dart` (PR-16)
  - **Caso de uso:** que listado y detalle usen la caché, y que en mobile no se vuelva a descargar lo que no cambió (FR-017).
  - **Éxito:**
    - `watchPage` y `watchDetail` usan T036 y aceptan `forceRefresh`.
    - La fuente remota manda `If-None-Match` si hay ETag y `!kIsWeb`, y devuelve `notModified`.
    - `bootstrap.dart` llama a `Hive.initFlutter()` y abre las dos cajas. Si falla (por ejemplo, IndexedDB bloqueado), usa `PokemonLocalDataSource.disabled()` y la app sigue sin caché (D35).
    - El Cubit del listado calcula `oldestFetchedAt`.
    - Los tests de T018 y T028 siguen en verde, y se agregan tests de 304.
  - **Archivos:** `pokemon_repository_impl.dart`, `pokeapi_remote_data_source.dart`, `pokemon_list_cubit.dart`, `lib/app/bootstrap.dart` y sus tests.
  - **Tamaño:** ~150 líneas · **Refs:** D12, contracts/pokeapi.md › Headers · **Commit:** `feat(data): serve pages and details through the cache`

- [x] T038 [P] [US3] Crear el monitor de conexión en `lib/core/connectivity/` (PR-17)
  - **Caso de uso:** saber cuándo se pierde y vuelve la red, sumando el plugin y las fallas (D14).
  - **Éxito:**
    - `ConnectionMonitor` combina el stream de `connectivity_plus` (que se inyecta) con lo que reporta `ConnectionInterceptor`: una falla de red da `offline` y una respuesta correcta da `online`.
    - Expone un `Stream<bool>` sin repetidos.
    - Tests con un plugin falso y un adapter falso.
  - **Archivos:** `connection_monitor.dart`, `connection_interceptor.dart` y sus tests.
  - **Tamaño:** ~150 líneas · **Refs:** D14 · **Commit:** `feat(core): add connection monitor`

- [x] T039 [US3] Crear `ConnectivityCubit` en `lib/app/connectivity/connectivity_cubit.dart` (PR-17)
  - **Caso de uso:** pasar por los estados online, sin red y restablecida (D8, FR-031).
  - **Éxito:**
    - Estados `Online`, `Offline` y `Restored`, con `acknowledge()` para pasar de `Restored` a `Online`.
    - `bloc_test` de todas las transiciones de data-model.md › ConnectivityCubit.
  - **Archivos:** `connectivity_cubit.dart` y su test.
  - **Tamaño:** ~130 líneas · **Refs:** D8, D14, data-model.md › Transiciones · **Commit:** `feat(app): add connectivity cubit`

- [x] T040 [US3] Agregar la franja de conexión en `lib/app/connectivity/connection_banner.dart` y en las páginas (PR-18)
  - **Caso de uso:** mostrar "Sin conexión, datos descargados hace …" y "Conexión restablecida · Actualizar" (FR-015, FR-031, D27 V5).
  - **Éxito:**
    - La franja va fija debajo de la barra superior:
      - gris neutro sin red;
      - tono suave al volver, con el botón "Actualizar", que llama a `refresh()` del Cubit de la pantalla y a `acknowledge()`.
    - La antigüedad sale de `relativeAge` (T011) con `oldestFetchedAt` (listado) o `fetchedAt` (detalle).
    - Se agrega en el listado y en el detalle.
    - Cableado (ninguna ficha anterior lo hacía): `bootstrap.dart` crea el `ConnectionMonitor`, suma el `ConnectionInterceptor` al `dio`, provee el monitor con `RepositoryProvider` (con `dispose` que llama a `monitor.dispose()`) y `ConnectivityCubit` con `BlocProvider` en la raíz.
    - Widget tests de los dos estados y del botón.
  - **Archivos:** `connection_banner.dart`, `pokemon_list_page.dart`, `pokemon_detail_page.dart`, `lib/app/bootstrap.dart` y sus tests.
  - **Tamaño:** ~190 líneas · **Refs:** D8, D27, `docs/mockups/v5-franja.html` · **Commit:** `feat(app): add connection banner`

- [x] T041 [US3] Agregar el refresco (deslizar en táctil y botón "Refrescar" en web y escritorio) en `lib/features/pokedex/presentation/list/` y `lib/features/pokedex/presentation/detail/` (PR-19)
  - **Caso de uso:** forzar datos frescos aunque estén vigentes (FR-030).
  - **Éxito:**
    - `refresh()` en los dos Cubits. En el listado trae de nuevo la página 1 y arma la lista desde ahí.
    - `RefreshIndicator` en las dos páginas. En la barra superior, un botón "Refrescar" si `kIsWeb` o la plataforma es de escritorio.
    - Sin red, el gesto termina sin error y los datos quedan.
    - Si el refresco responde bien, también llama a `ConnectivityCubit.acknowledge()`, así desaparece la franja de "Conexión restablecida" (FR-031, D8).
    - `bloc_test` y widget tests.
  - **Archivos:** los dos Cubits, las dos páginas y sus tests.
  - **Tamaño:** ~150 líneas · **Refs:** D5, US3 escenarios 9 y 10 · **Commit:** `feat(app): add pull-to-refresh and refresh button`

- [x] T042 [US3] Agregar el golden de la franja y un script de build web en `tool/build_web.sh` (PR-19)
  - **Caso de uso:** fijar el diseño de la franja y poder probar la recarga sin red en web (D3).
  - **Éxito:**
    - Golden "listado con datos y franja sin conexión" en 390.
    - `tool/build_web.sh` corre `fvm flutter build web --release --no-web-resources-cdn` (con `--dart-define=E2E=true` opcional).
    - Prueba manual documentada en el PR: con la build servida, DevTools en Offline y recargar `/#/pokemon/25` muestra el detalle guardado (quickstart V12).
  - **Archivos:** `test/goldens/list_golden_test.dart`, `tool/build_web.sh`.
  - **Tamaño:** ~40 líneas · **Refs:** D3, D13, quickstart V12 · **Commit:** `test(goldens): add offline banner golden and web build script`

**Checkpoint**: el modo offline está completo (quickstart V7 a V12).

---

## Phase 6: User Story 4 - Pantallas grandes, landscape y web (Priority: P4)

**Goal**: grilla desde 600 px, detalle en dos columnas desde 840 px y en horizontal, ancho máximo de 1200 px, interacción de escritorio y rutas con `#`.

**Independent Test**: anchos de 400, 700, 1000 y 1600 px; rotar; teclado y mouse; link directo (quickstart V13 a V15).

- [x] T043 [US4] Agregar los cortes de layout y la grilla del listado en `lib/core/layout/breakpoints.dart` y `pokemon_list_page.dart` (PR-20)
  - **Caso de uso:** una columna por debajo de 600 px y grilla desde ahí, con un ancho máximo de 1200 px (FR-020, FR-022, FR-025).
  - **Éxito:**
    - Constantes 600, 840 y 1200.
    - Desde 600 px, `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200)`.
    - Contenido centrado con `ConstrainedBox(maxWidth: 1200)`.
    - Al rotar no se pierde la posición.
    - Widget tests en 400, 700 y 1600 px (cantidad de columnas y ancho).
  - **Archivos:** `breakpoints.dart`, `pokemon_list_page.dart` y sus tests.
  - **Tamaño:** ~160 líneas · **Refs:** D6, contracts/ui.md › Layouts · **Commit:** `feat(layout): add breakpoints and responsive grid`

- [x] T044 [US4] Pasar el detalle a dos columnas desde 840 px y en horizontal en `pokemon_detail_page.dart` (PR-20)
  - **Caso de uso:** imagen al costado de los datos, con el texto a unos 70 caracteres por línea (FR-021).
  - **Éxito:**
    - Con un ancho de 840 px o más, o con orientación horizontal, se usa un `Row`: imagen a la izquierda y secciones a la derecha, con un ancho máximo legible.
    - Widget tests en 390 × 844, 844 × 390 y 1280 × 800.
  - **Archivos:** `pokemon_detail_page.dart` y su test.
  - **Tamaño:** ~120 líneas · **Refs:** D27 V2, `docs/mockups/v2-detalle.html` · **Commit:** `feat(layout): add two-column detail layout`

- [x] T045 [US4] Agregar la interacción de escritorio en `pokemon_card.dart` (PR-21)
  - **Caso de uso:** hover, cursor de mano, foco visible y Enter para abrir (FR-025).
  - **Éxito:**
    - La tarjeta sube de elevación en hover, usa `SystemMouseCursors.click`, muestra un foco visible y se abre con Enter.
    - Widget test con Tab y Enter.
  - **Archivos:** `pokemon_card.dart` y su test.
  - **Tamaño:** ~90 líneas · **Refs:** FR-025, US4 escenarios 7 y 9 · **Commit:** `feat(ui): add hover, focus and keyboard support to cards`

- [x] T046 [US4] Probar las rutas web (link directo, atrás y adelante) en `test/app/router_test.dart` (PR-21)
  - **Caso de uso:** que `/#/pokemon/25` abra directo y que atrás y adelante funcionen (FR-023, SC-007).
  - **Éxito:**
    - Tests del router con `GoRouter` usando `initialLocation: '/pokemon/25'`.
    - `pop` vuelve a `/`, y la posición y lo cargado del listado se conservan.
  - **Archivos:** `test/app/router_test.dart`.
  - **Tamaño:** ~100 líneas · **Refs:** D13, US4 escenarios 5 y 6 · **Commit:** `test(router): cover deep links and back navigation`

- [x] T047 [US4] Regenerar los goldens de 1280 px con la grilla en `test/goldens/goldens/` (PR-21)
  - **Caso de uso:** que los goldens reflejen el diseño de escritorio.
  - **Éxito:** `fvm flutter test --update-goldens test/goldens` actualiza solo los PNG de 1280, y el PR los muestra.
  - **Archivos:** `test/goldens/goldens/*_1280.png`.
  - **Tamaño:** ~0 líneas · **Refs:** D24 · **Commit:** `test(goldens): update desktop goldens for the grid`

**Checkpoint**: las cuatro historias funcionan de forma independiente.

---

## Phase 7: Identidad visual (FR-036 a FR-039)

**Purpose**: color de cada Pokémon, colores de tipo y tema `fidelity` (D28, D30). PR-22 se puede hacer en paralelo desde el final de PR-01.

- [x] T048 [P] [US1] Crear el helper de color en `lib/core/color/dominant_color.dart` (PR-22)
  - **Caso de uso:** sacar el color predominante de una miniatura y elegir el texto por contraste (FR-036, FR-039, D30).
  - **Éxito:**
    - `Color? colorPredominante(Uint8List rgba)` es pura: histograma por tono que ignora los píxeles con alfa menor a 200, los casi blancos (luminancia mayor a 0,9) y los casi negros (menor a 0,05); devuelve `null` si no queda nada.
    - `Color onColorFor(Color background)` devuelve `Colors.white` o negro puro `Color(0xFF000000)`, el que dé mayor contraste según WCAG (D31).
    - Tests con buffers sintéticos: todo transparente, un color dominante, todo blanco y la elección de texto en Fuego, Eléctrico y Siniestro.
  - **Archivos:** `dominant_color.dart` y su test.
  - **Tamaño:** ~150 líneas · **Refs:** D30, contracts/ui.md › Identidad visual · **Commit:** `feat(color): add dominant color and contrast helpers`

- [x] T049 [US2] Crear el tema `fidelity` y los colores de tipo en `lib/app/theme.dart` y `lib/app/type_colors.dart` (PR-22)
  - **Caso de uso:** rojo saturado, superficies neutras y una píldora por tipo (FR-039, D28 V6).
  - **Éxito:**
    - `ColorScheme.fromSeed(seedColor: Color(0xFFE21C25), dynamicSchemeVariant: DynamicSchemeVariant.fidelity)` para claro y oscuro, con superficies neutras (grafito en modo oscuro) y `AppBarTheme` rojo con texto blanco.
    - `PokemonTypeColors extends ThemeExtension` con los 18 colores de la tabla de contracts/ui.md.
    - Un test verifica que para cada tipo `onColorFor` cumple contraste ≥ 4,5 con texto normal o ≥ 3 con texto grande; si alguno no llega, el test lo lista.
  - **Archivos:** `theme.dart`, `type_colors.dart` y sus tests.
  - **Depende de:** T048 (el test de contraste usa `onColorFor`).
  - **Tamaño:** ~170 líneas · **Refs:** D28, contracts/ui.md · **Commit:** `feat(theme): add fidelity theme and type colors`

- [x] T050 [US1] Crear la memoria de colores y la lectura de píxeles en `lib/app/pokemon_color_cache.dart` (PR-23)
  - **Caso de uso:** calcular el color una vez por Pokémon por sesión, sin repetirlo al volver a mostrar la tarjeta (D30).
  - **Éxito:**
    - `PokemonColorCache` mantiene un `Map<int, Color?>` y expone `Future<Color?> colorFor(int id, ImageProvider image)`, que resuelve los bytes RGBA de la imagen ya cargada y llama a T048.
    - El cálculo se inyecta (`ColorResolver`), así los goldens usan un color fijo.
    - En debug, registra cuánto tarda cada cálculo.
    - Se provee con `RepositoryProvider` en `app.dart`.
    - Tests con un resolver falso: memoriza y calcula una sola vez por id.
  - **Archivos:** `pokemon_color_cache.dart`, `app.dart` y sus tests.
  - **Tamaño:** ~130 líneas · **Refs:** D30 · **Commit:** `feat(color): add per-session pokemon color cache`

- [x] T051 [US1] Teñir las tarjetas con el color de cada Pokémon en `pokemon_card.dart` (PR-23)
  - **Caso de uso:** fondo al 10 % del color de la miniatura y tarjeta neutra si no hay color (FR-037).
  - **Éxito:**
    - La tarjeta pide el color a `PokemonColorCache` cuando se construye y lo aplica con 10 % de opacidad, sin saltos de layout.
    - Widget tests: con color y sin color.
    - Los goldens se regeneran con el color fijo.
  - **Archivos:** `pokemon_card.dart`, sus tests y los PNG.
  - **Tamaño:** ~80 líneas · **Refs:** D28 V8.2, US1 escenario 9 · **Commit:** `feat(list): tint cards with each pokemon's color`

- [x] T052 [US2] Aplicar el color a la cabecera, las píldoras de tipo y las barras del detalle en `lib/features/pokedex/presentation/detail/widgets/` (PR-24)
  - **Caso de uso:** el mismo color que la tarjeta, o el del tipo como respaldo (FR-038, FR-039).
  - **Éxito:**
    - La cabecera usa `PokemonColorCache` con el sprite del mismo id.
    - Si da `null`, o una luminancia mayor a 0,85 o menor a 0,08, usa el color del tipo principal (T049).
    - El texto va con `onColorFor`.
    - Los tipos son píldoras de su color y las barras usan el color de la cabecera.
    - Widget tests de cada respaldo.
    - Los goldens se regeneran.
  - **Archivos:** `detail_header.dart`, `stat_bars.dart`, una píldora nueva en `lib/features/pokedex/presentation/widgets/type_pill.dart`, sus tests y los PNG.
  - **Tamaño:** ~170 líneas · **Refs:** D28 V7 y V8, US2 escenario 5 · **Commit:** `feat(detail): color header, type pills and stat bars`

**Checkpoint**: identidad visual completa (`docs/mockups/` V6 a V8).

---

## Phase 8: Seguridad tardía (D18)

- [x] T053 Declarar la CSP en `web/index.html` y verificarla en la build release (PR-25)
  - **Caso de uso:** que la web solo se conecte con la PokéAPI y con raw.githubusercontent.com (FR-034).
  - **Éxito:**
    - `<meta http-equiv="Content-Security-Policy">` con el borrador de [research.md](research.md#seguridad-d18-borrador-de-la-csp).
    - Con `tool/build_web.sh` y la app servida, la consola de Chrome no muestra violaciones y la pestaña Network no tiene pedidos a `fonts.gstatic.com` (quickstart V16).
    - Si hizo falta relajar una directiva (por ejemplo `'unsafe-inline'` en estilos), el PR lo explica.
  - **Archivos:** `web/index.html`.
  - **Tamaño:** ~15 líneas · **Refs:** D18, research.md · **Commit:** `feat(security): add content security policy for web`

---

## Phase 9: E2E (D19)

- [x] T054 Armar el andamiaje de Playwright en `e2e/` y el flag de semántica en `lib/main.dart` (PR-26)
  - **Caso de uso:** correr casos de uso contra la build web, con elementos encontrables por etiqueta.
  - **Éxito:**
    - `e2e/package.json` (con `@playwright/test`, `typescript` y `tsx`), `tsconfig.json` y `playwright.config.ts`, con `webServer` que corre `python3 -m http.server 8080 -d ../build/web` y video siempre.
    - `main.dart` llama a `SemanticsBinding.instance.ensureSemantics()` si `const bool.fromEnvironment('E2E')`.
    - `e2e/README.md` explica cómo correrlo.
    - `npm test` corre un caso trivial (el título "Pokédex").
  - **Archivos:** `e2e/package.json`, `e2e/tsconfig.json`, `e2e/playwright.config.ts`, `e2e/README.md`, `e2e/level2/smoke.spec.ts`, `lib/main.dart`.
  - **Tamaño:** ~120 líneas · **Refs:** D19 · **Commit:** `test(e2e): add Playwright harness for the web build`

- [x] T055 [P] Escribir los casos de uso en `e2e/casos/CU-001.md` a `CU-010.md` (PR-26)
  - **Caso de uso:** los mismos casos sirven para la spec, para el nivel 2 y para el agente del nivel 3.
  - **Éxito:**
    - 10 archivos con frontmatter (id, título, prioridad), objetivo, pasos, resultado esperado verificable y variantes, a partir de la lista de `docs/PLAN.md` §6 y de los escenarios de quickstart.
  - **Archivos:** `e2e/casos/*.md`.
  - **Tamaño:** ~150 líneas · **Refs:** docs/PLAN.md §6, quickstart.md · **Commit:** `docs(e2e): add use cases CU-001 to CU-010`

- [x] T056 Escribir las specs de nivel 2 de CU-001 a CU-005 en `e2e/level2/` (PR-27)
  - **Caso de uso:** verificar listado, paginación, detalle y vuelta, link directo e id inválido.
  - **Éxito:** una spec por caso, que busca los elementos por rol y etiqueta (FR-028). Pasa contra la build E2E.
  - **Archivos:** `e2e/level2/cu-001.spec.ts` a `cu-005.spec.ts`.
  - **Tamaño:** ~140 líneas · **Refs:** D19 · **Commit:** `test(e2e): add level 2 specs for CU-001 to CU-005`

- [x] T057 Escribir las specs de nivel 2 de CU-006 a CU-010 en `e2e/level2/` (PR-27)
  - **Caso de uso:** verificar offline con datos y sin datos, recarga sin red, responsive y revalidación sin bytes nuevos.
  - **Éxito:** usan `context.setOffline`, `page.setViewportSize` y el log de red de Playwright. Pasan contra la build E2E.
  - **Archivos:** `e2e/level2/cu-006.spec.ts` a `cu-010.spec.ts`.
  - **Tamaño:** ~140 líneas · **Refs:** D3, D19 · **Commit:** `test(e2e): add level 2 specs for CU-006 to CU-010`

- [x] T058 Escribir el runner del agente (nivel 3) en `e2e/agent/`; solo si a las 13:00 el resto está listo (PR-28)
  - **Caso de uso:** que un LLM recorra los casos como un usuario y deje un veredicto con video (D19).
  - **Éxito:**
    - LLM compatible con OpenAI configurado con `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL`, leídos solo de las variables de entorno del proceso (D38): el runner no carga archivos. Si no están, avisa y corre solo el nivel 2.
    - `LLM_THINKING` (`off`, `low`, `high` o `xhigh`; por defecto `off`) y `LLM_MAX_PARALLEL` (por defecto 4), según D38. Cada paso manda solo el árbol de accesibilidad actual y un resumen corto de los anteriores, para cuidar el contexto.
    - Herramientas: navegar solo dentro de `localhost`, tocar o escribir por etiqueta, leer el árbol de accesibilidad, cortar o volver la red, cambiar el tamaño de ventana y capturar pantalla.
    - Límites por caso: 25 pasos y 3 minutos.
    - Veredicto `PASS`, `FAIL` o `BLOCKED`; uno que no se reconoce cuenta como `FAIL`.
    - Deja `e2e/out/report.html`.
    - Nunca loguea la clave.
  - **Archivos:** `e2e/agent/*.ts`.
  - **Tamaño:** ~350 líneas · **Refs:** D19, docs/PLAN.md §6 bis · **Commit:** `test(e2e): add level 3 agent runner`

---

## Phase 10: Entrega (Polish & Cross-Cutting Concerns)

- [x] T059 Llevar la cobertura de `domain` y `data` a 80 % o más y reportarla en `docs/COVERAGE.md` (PR-29)
  - **Caso de uso:** la meta de D24.
  - **Éxito:** `fvm flutter test --coverage` más un resumen por carpeta (con `lcov --summary` o un script) en `docs/COVERAGE.md`. Tests extra donde falte.
  - **Archivos:** tests y `docs/COVERAGE.md`.
  - **Tamaño:** variable, siempre por debajo de 500 · **Commit:** `test: raise domain and data coverage to 80%`

- [ ] T060 Medir los criterios de éxito SC-001 a SC-009 en `docs/MEASUREMENTS.md` (Alejo y el agente principal)
  - **Caso de uso:** respaldar con números el README (D4).
  - **Éxito:**
    - Tiempos (SC-001 y SC-004) y bytes por página, con el log de red (SC-002 y SC-003).
    - Recorrido completo (SC-005), anchos (SC-006), links (SC-007) y fallos (SC-008).
    - 60 fps en modo profile en el Redmi Note 13 Pro+ y el iPhone 11 (SC-009).
    - Tiempo del helper de color, con el log de T050.
  - **Archivos:** `docs/MEASUREMENTS.md`.
  - **Commit:** `docs(measurements): record success criteria results`

- [ ] T061 Validar a mano los escenarios V1 a V16 de quickstart.md en Chrome, Android e iOS (Alejo)
  - **Éxito:** cada escenario queda marcado como OK, con una nota en `docs/AI_USAGE.md` › "Qué se verificó a mano". Incluye modo avión, landscape y la recarga web sin red.

- [ ] T062 Escribir el README (cómo correrlo, las 9 respuestas, seguridad y la aclaración de proyecto de fans) en `README.md` (PR-30)
  - **Caso de uso:** el entregable que pide el enunciado.
  - **Éxito:**
    - Instrucciones para mobile, web en desarrollo y web final sin red.
    - Las 9 respuestas del enunciado, con referencias a `docs/DECISIONS.md`, a los números de T060 y a los commits y PRs.
    - Una sección de seguridad (D18) con `git config core.hooksPath .githooks`.
    - La aclaración de que es un proyecto de fans, sin afiliación (D28).
  - **Archivos:** `README.md`.
  - **Commit:** `docs(readme): add run instructions and the nine answers`

- [ ] T063 Mergear la rama a `main`, hacer público el repo `aoalejo/draftea-pokedex` en GitHub y avisar (Alejo)
  - **Éxito:** `main` tiene todo el trabajo, el repo es público y el aviso está enviado antes de las 15:59.

---

## Phase 11: Low Priority (solo si queda tiempo; cada una arranca con su propio grill, D1)

- [ ] T064 Master-detail desde 1200 px (grill en `docs/DECISIONS.md`, mockup en `docs/mockups/`): grill, mockup y después la ficha
- [ ] T065 "Mostrar variaciones" (D9) (grill en `docs/DECISIONS.md`, mockup en `docs/mockups/`): grill, mockup y después la ficha
- [x] T066 Inglés como segundo idioma, con selector, en `lib/l10n/` y `lib/app/locale/` (PR-33, D39)
  - **Caso de uso:** ver la app en inglés o en español y que la elección se recuerde.
  - **Éxito:**
    - `lib/l10n/app_en.arb` con todas las claves del ARB en español traducidas (textos, tipos y estadísticas), regenerado con `gen-l10n`. `supportedLocales` incluye `es` y `en`.
    - `LocaleCubit` en `lib/app/locale/`:
      - Idioma inicial: el guardado; si no hay, el del sistema si es `es` o `en`; si no, `es`.
      - Guarda la elección en la caja de Hive `settings_v1` (clave `locale`).
      - Si la caja no abre, funciona en memoria (D35).
    - `LanguageMenuButton`: ícono de globo en la barra del listado y del detalle, a la izquierda de "Refrescar", con un menú "Español / English" y una marca en el actual.
    - El formato de altura y peso y las fechas de la antigüedad siguen el idioma ("1.7 m" o "1,7 m"). `initializeDateFormatting` cubre los dos idiomas.
    - Tests:
      - `bloc_test` del Cubit: inicial según el sistema, guardado y cambio.
      - Un widget test que cambia a inglés y ve "Fire" y "Height".
      - Formatos en inglés.
    - Los goldens siguen en español, sin cambios.
  - **Archivos:** el ARB en inglés y sus generados, `lib/app/locale/*`, `app.dart`, `bootstrap.dart`, las dos páginas (solo la acción de la barra), `lib/core/format/*` y los tests.
  - **Tamaño:** ~350 líneas sin generados. Si pasa de 500, se parte en: inglés y formato por un lado, y selector y persistencia por otro.
  - **Commit:** `feat(l10n): add English with a language selector`

- [x] T067 Hero, barras animadas e indicador de tipos (PR-34, D40)
  - **Caso de uso:** darle continuidad al paso del listado al detalle y un toque "Pokémon" a la carga.
  - **Éxito:**
    - **Hero:** el sprite de `pokemon_card.dart` y la imagen de `detail_header.dart` comparten `Hero(tag: 'pokemon-image-$id')`.
    - **Cabecera de tamaño fijo (D43):** `DetailHeader` reserva siempre el lugar del artwork (200 px), también en la vista previa, con el sprite centrado en ese lugar. Al llegar el artwork no cambia ningún tamaño. Test: la altura de la cabecera es igual con vista previa y con datos.
    - **Barras:** `StatBars` anima cada barra de 0 a su valor en 600 ms, con ease-out y 60 ms de desfase entre barras, cuando aparece.
    - **Indicador:** `TypePillsLoader` (nuevo, en `lib/features/pokedex/presentation/widgets/`) muestra tres píldoras de tipos distintos elegidos al azar, que rebotan en secuencia. Los colores salen de `PokemonTypeColors` y las etiquetas de l10n. El `Random` se inyecta para los tests. Reemplaza el contenido de `LoadingMoreBar`.
    - **Movimiento reducido** (`MediaQuery.disableAnimations`): sin animación. Las barras aparecen llenas y las píldoras quietas.
    - **Tests:** tags del Hero, barras en 0 y llenas después de `pump(600ms)`, movimiento reducido, y el indicador con `Random` fijo (tres tipos distintos).
    - **Goldens:** se regeneran si cambian, con las animaciones terminadas.
  - **Archivos:** `pokemon_card.dart`, `detail_header.dart`, `stat_bars.dart`, `list_status_views.dart`, `type_pills_loader.dart` y sus tests.
  - **Tamaño:** ~250 líneas.
  - **Commit:** `feat(ui): add hero transition, animated stat bars and type pills loader`

- [x] T068 Rubik en títulos y números (PR-35, D41; va antes que T067, que se rebasea sobre esta porque toca los mismos widgets)
  - **Caso de uso:** darle carácter a la tipografía sin cambiar la lectura de los textos.
  - **Éxito:**
    - **Fuente:** `assets/fonts/Rubik-Variable.ttf` y su `OFL.txt`, declarados en `pubspec.yaml` como familia `Rubik`.
    - **Dónde se aplica:** en el tema, con un estilo de títulos que use `fontFamily: 'Rubik'` y `FontVariation('wght', …)`:
      - el título de la barra;
      - el nombre y el número de la tarjeta;
      - el nombre y el número de la cabecera del detalle;
      - los valores de las estadísticas.
      El resto sigue en Roboto.
    - **Verificación:** el test de CSP y la recarga sin red siguen en verde (la fuente se sirve desde el mismo origen). Los goldens se regeneran si cambian.
  - **Archivos:** la fuente y su licencia, `pubspec.yaml`, `theme.dart`, los widgets mencionados y sus tests.
  - **Tamaño:** ~80 líneas, sin contar la fuente.
  - **Commit:** `feat(theme): use Rubik for titles and numbers`

- [x] T069 Tarjeta del listado horizontal (PR-38, D44)
  - **Caso de uso:** que la tarjeta aproveche el ancho y se lea como una ficha: el sprite a la izquierda, el número y el nombre a la derecha.
  - **Éxito:**
    - **Forma:** `Card` con `RoundedRectangleBorder` cuyo radio izquierdo es la mitad del alto real de la tarjeta (con `LayoutBuilder`) y el derecho 12 px. Con foco, la misma forma con borde `primary` de 2 px.
    - **Círculo:** el de hoy (88 px, borde del color del número, Hero y `PokemonImage` de 76 px), centrado en x = alto / 2 y en el medio en vertical.
    - **Texto:** a la derecha, con 16 px de margen, alineado a la derecha y centrado en vertical: el número (mismo estilo de hoy, dentro de un `FittedBox` que solo achica) y debajo el nombre (Rubik 700, 18 px, color de texto normal, una línea con puntos suspensivos). El bloque de texto nunca se superpone con el círculo.
    - **Grilla:** `_cardHeight = 120`; columnas = `max(1, floor((ancho + 12) / (300 + 12)))` desde 600 px, 1 por debajo.
    - **Tests:** el test de la tarjeta (forma en reposo y con foco) y el de columnas del listado (400 → 1, 700 → 2, 1600 → 3) actualizados; `overflow_sweep_test` en verde; goldens del listado regenerados.
  - **Archivos:** `pokemon_card.dart`, `pokemon_list_page.dart`, sus tests y los goldens del listado.
  - **Tamaño:** ~150 líneas.
  - **Commit:** `feat(list): lay out the card horizontally`

---

## PRs (D29)

| PR | Rama | Tareas | Líneas aprox. | Depende de | En paralelo con |
|---|---|---|---|---|---|
| PR-01 | `pr/01-setup` | T001–T006 | 255 | — | — |
| PR-02 | `pr/02-domain` | T008 | 360 | PR-01 | PR-03, PR-04, PR-22 |
| PR-02b | `pr/02b-domain-contract` | T007, T009 | 170 | PR-02 | PR-07, PR-22 |
| PR-03 | `pr/03-format` | T010–T011 | 200 | PR-01 | PR-02, PR-04, PR-22 |
| PR-04 | `pr/04-network-ids` | T012–T015 | 220 | PR-01 | PR-02, PR-03, PR-22 |
| PR-05 | `pr/05-list-data` | T016 | 220 | PR-02b, PR-04 | PR-07 |
| PR-05b | `pr/05b-list-remote` | T017 | 310 | PR-05 | PR-07 |
| PR-06 | `pr/06-list-cubit` | T018 | 177 | PR-05b | PR-07, PR-14 |
| PR-06b | `pr/06b-list-cubit` | T019 | 490 | PR-02b | PR-06 |
| PR-07 | `pr/07-list-widgets` | T020–T021 | 313 | PR-02b, PR-03 | PR-05, PR-06 |
| PR-07b | `pr/07b-list-status` | T022 | 390 | PR-02b, PR-03 | PR-07 |
| PR-08 | `pr/08-list-page-app` | T023–T024 | 290 | PR-06, PR-06b, PR-07, PR-07b | PR-14 |
| PR-09 | `pr/09-list-tests` | T025–T026 | 280 | PR-08 | PR-10, PR-12 |
| PR-10 | `pr/10-detail-dto` | T027 | 300 | PR-02 | PR-06, PR-11 |
| PR-10b | `pr/10b-detail-remote` | T028 | 250 | PR-06, PR-10 | PR-09, PR-12 |
| PR-11 | `pr/11-detail-cubit` | T029 | 250 | PR-02b | PR-06, PR-10 |
| PR-12 | `pr/12-detail-widgets` | T031 (cabecera y datos) | 349 | PR-02, PR-03, PR-07 | PR-09, PR-10, PR-11 |
| PR-12b | `pr/12b-detail-sections` | T031 (estadísticas, habilidades y skeleton) | 392 | PR-02, PR-03 | PR-12 |
| PR-13 | `pr/13-detail-page` | T032 y T030 | 496 | PR-08, PR-11, PR-12, PR-12b | PR-09 |
| PR-13b | `pr/13b-detail-goldens` | T033 | 120 | PR-13 | PR-13c |
| PR-13c | `pr/13c-detail-url` | Corrección de FR-023 (URL del detalle) | 45 | PR-13 | PR-13b |
| PR-14 | `pr/14-cache-local` | T034–T035 | 485 | PR-02 | PR-06 a PR-13 |
| PR-15 | `pr/15-cache-loader` | T036 (loader) | 490 | PR-14 | PR-09 a PR-13 |
| PR-15b | `pr/15b-local-hardening` | T036 (fuente local, D35) | 130 | PR-14 | PR-15 |
| PR-16 | `pr/16-cache-wiring` | T037 (ETag y 304) | 210 | PR-15, PR-15b, PR-10b | PR-17 |
| PR-16b | `pr/16b-cache-wiring-repo` | T037 (repositorio y cajas de Hive) | 355 | PR-16 | PR-17 |
| PR-17 | `pr/17-connectivity` | T038 | 310 | PR-04 | PR-14 a PR-16 |
| PR-17b | `pr/17b-connectivity-cubit` | T039 | 230 | PR-17 | PR-14 a PR-16 |
| PR-18 | `pr/18-banner-refresh` | T040 | 477 | PR-17b, PR-13 | — |
| PR-19 | `pr/19-refresh` | T041–T042 | 190 | PR-18, PR-16 | PR-20 |
| PR-20 | `pr/20-responsive` | T043, T044 y T047 | 300 | PR-19 | PR-21, PR-24 |
| PR-21 | `pr/21-desktop-web` | T045–T046 | 190 | PR-13c | PR-19, PR-24 |
| PR-22 | `pr/22-theme-color` | T048–T049 | 320 | PR-01 | PR-02 a PR-21 |
| PR-23 | `pr/23-card-tint` | T050–T051 | 210 | PR-22, PR-09 | — |
| PR-24 | `pr/24-detail-color` | T052 | 170 | PR-23, PR-13 | PR-19, PR-21 |
| PR-25 | `pr/25-csp` | T053, con un test E2E de violaciones | 80 | PR-22b, PR-26 | PR-19 |
| PR-22b | `pr/22b-roboto-family` | Roboto fija en el tema (lo encontró el test de CSP) | 6 | PR-22 | — |
| PR-26 | `pr/26-e2e-harness` | T054–T055 | 270 | PR-08 | PR-25 |
| PR-27 | `pr/27-e2e-level2` | T056–T057 | 280 | PR-26, PR-19, PR-21 | — |
| PR-28 | `pr/28-e2e-agent` | T058 | 350 | PR-27 | — |
| PR-29 | `pr/29-coverage` | T059 | < 400 | todo lo anterior | PR-30 |
| PR-30 | `pr/30-readme` | T062 | (doc) | T060 | PR-29 |
| PR-33 | `pr/33-english` | T066 | 350 | — | PR-34 |
| PR-34 | `pr/34-animations` | T067 | 250 | PR-35, PR-36 | PR-33 |
| PR-35 | `pr/35-rubik` | T068 | 80 | — | PR-33, PR-36 |
| PR-36 | `pr/36-image-placeholder` | Corrección: velo gris al cargar imágenes en mobile | 40 | — | PR-33 |
| PR-38 | `pr/38-horizontal-card` | T069 ([#58](https://github.com/aoalejo/draftea-pokedex/pull/58)) | 280 | — | — |

## Cobertura de requisitos

| Requisito | Tareas |
|---|---|
| FR-001, FR-002 | T016, T021, T023, T010 |
| FR-003, FR-004, FR-005 | T017, T018, T019, T023 |
| FR-006 | T014, T016 |
| FR-007 | T019, T022, T025 |
| FR-008 | T020 |
| FR-009, FR-010 | T027, T028, T031 |
| FR-011, FR-012 | T029, T032 |
| FR-013 a FR-018 | T034, T035, T036, T037 |
| FR-019 | T035, T042 |
| FR-020, FR-021, FR-022 | T043, T044 |
| FR-023, FR-024 | T030, T046 |
| FR-025 | T043, T045 |
| FR-026 | T007, T022 |
| FR-027 | T012 |
| FR-028 | T021, T054 |
| FR-029 | T012, T053 |
| FR-030 | T041 |
| FR-031 | T038, T039, T040 |
| FR-032 | T022, T031 |
| FR-033 | T002, T053 |
| FR-034 | T053 |
| FR-035 | T004, T011 |
| FR-036 | T048, T050 |
| FR-037 | T021, T051 |
| FR-038 | T052 |
| FR-039 | T048, T049, T052 |
| SC-001 a SC-009 | T060 (y SC-002/003 con T013) |

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1):** no depende de nada. Es el PR-01.
- **Foundational (Phase 2):** depende de PR-01 y bloquea las historias. Sus PRs (PR-02, PR-03 y PR-04) van en paralelo; PR-02b (T007 y T009) sale de partir PR-02 por tamaño y va después de él.
- **US1 (Phase 3):** después de Foundational. Es el MVP.
- **US2 (Phase 4):** reutiliza el repositorio y el router de US1, pero se puede probar sola, entrando por `/#/pokemon/25`.
- **US3 (Phase 5):** PR-14, PR-15 y PR-17 arrancan en paralelo con US1 y US2. PR-16, PR-18 y PR-19 necesitan US2.
- **US4 (Phase 6):** necesita las páginas de US1 y US2.
- **Identidad visual (Phase 7):** PR-22 va en paralelo desde PR-01; PR-23 y PR-24 van después de las páginas.
- **Seguridad, E2E y entrega:** en ese orden, con el corte de las 13:00 (D29).

### Within Each Story

- Los tests van junto a cada tarea; las del Cubit y el repositorio, antes de la UI.
- Primero la vista pura y su contenedor, después los widget tests y los goldens.

### Parallel Opportunities

- **Después de PR-01:** PR-02, PR-03, PR-04 y PR-22, en 4 worktrees.
- **Durante US1 y US2:** PR-14, PR-15 y PR-17 (caché y conectividad), que no tocan los archivos de las páginas.
- **Dentro de un PR:** las tareas `[P]`.

---

## Parallel Example: User Story 1

```bash
# Después de PR-05, en worktrees separados:
PR-06: "T018 watchPage online en lib/features/pokedex/data/pokemon_repository_impl.dart" + "T019 PokemonListCubit"
PR-07: "T020 PokemonImage" + "T021 PokemonCard" + "T022 vistas de estado"   # archivos distintos, sin dependencias entre sí
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. PR-01, después PR-02, PR-03 y PR-04 en paralelo, y después PR-05 a PR-09.
2. **Parar y validar:** quickstart V1 a V4 en Chrome. Es el primer entregable, con algo para mostrar.

### Incremental Delivery

1. **US1:** el MVP.
2. **US2:** el detalle (V5 y V6).
3. **US3:** offline (V7 a V12).
4. **US4:** responsive y web (V13 a V15).
5. **Identidad visual:** pasa los mockups V6 a V8 a la app.
6. **CSP:** V16.
7. **E2E:** nivel 2; el nivel 3 depende del corte.
8. **Entrega:** desde las 14:00, sin recortes. Si falta tiempo, se recorta en el orden de D29.

---

## Notes

- Las tareas marcadas "(Alejo)" no las hace un agente: las hace Alejo, o el agente principal con él.
- Las tareas de Low Priority no tienen ficha a propósito: cada una arranca con su propio grill (D1).
- Todo el trabajo de US1 a US4 tiene que pasar `analyze` y los tests antes del merge de cada PR (constitución, definición de hecho).
