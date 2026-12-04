# Pokédex · Flutter Mobile + Web

Pokédex en Flutter para **iOS, Android y Web**, con datos de la [PokéAPI](https://pokeapi.co/). Tiene listado paginado con scroll infinito, detalle, soporte **offline** (también al recargar la web sin red) y estado con **Cubit** (flutter_bloc).

> Proyecto de fans hecho para un challenge técnico. No está afiliado a The Pokémon Company, Nintendo, Game Freak ni Creatures, ni cuenta con su respaldo. "Pokémon" y los nombres de los Pokémon son marcas de sus dueños. Los datos y las imágenes vienen de la PokéAPI y de su repositorio de sprites.

## Qué hace

- **Listado** de los 1025 Pokémon de la Pokédex nacional, en páginas de 30. Hay scroll infinito, con un "cargar más" de respaldo, y estados de carga, vacío, error con reintentar y fin de lista.
- **Detalle:** imagen grande, número, tipos con sus colores, altura, peso, estadísticas base con barras y habilidades, marcando la oculta. Se entra desde el listado, con vista previa mientras carga, o por link directo (`/#/pokemon/25`). Un id inválido muestra "no encontrado" sin consultar a la API.
- **Offline:**
  - Lo ya visto queda guardado: las páginas y los detalles abiertos.
  - Si lo guardado está vigente, se muestra sin consultar. Si venció, se muestra igual y se revalida en segundo plano.
  - Sin conexión aparece una franja: "Sin conexión, datos descargados hace …". Cuando vuelve la red, cambia a "Conexión restablecida", con un botón para actualizar.
  - Para forzar datos frescos: deslizar para refrescar en táctil, o el botón "Refrescar" en web y escritorio.
- **Responsive:**
  - Una columna en teléfono y, desde 600 px, una grilla de tarjetas de al menos 300 px. El detalle pasa a dos columnas desde 840 px o en horizontal. El ancho máximo del contenido es de 1200 px.
  - En web: hover, foco visible, teclado y scroll con rueda.
- **Idiomas:** español e inglés, con un selector en la barra que recuerda la elección (D39).
- **Identidad visual:**
  - **Tarjeta horizontal** (D44): el sprite va en un círculo dentro del extremo redondo, y a la derecha van el número grande y el nombre.
  - **Color:** cada tarjeta se tiñe con el color predominante de su Pokémon, y el detalle usa ese color en la cabecera y en las barras.
  - **Tipos:** llevan sus colores clásicos, con contraste AA.
  - **Tipografía:** Rubik en títulos y números (D41).
  - **Animaciones** (D40), que respetan "reducir movimiento":
    - el sprite viaja del listado a la cabecera del detalle (Hero);
    - las barras de estadísticas se llenan al entrar;
    - mientras carga más, rebotan tres píldoras de tipo.

## Cómo correrlo

Requisitos: [FVM](https://fvm.app/) con Flutter 3.35.7 (fijado en `.fvmrc`).

```bash
fvm install
fvm flutter pub get
```

| Qué | Comando |
|---|---|
| Web (debug) | `fvm flutter run -d chrome` |
| iOS | `fvm flutter run -d <simulador-o-dispositivo>` |
| Android | `fvm flutter run -d <emulador-o-dispositivo>` |
| Web release, igual a la entrega | `tool/build_web.sh` y servir `build/web` (por ejemplo, `python3 -m http.server 8081 -d build/web`) |
| Análisis estático | `fvm flutter analyze` |
| Tests (unitarios, de widgets, goldens) | `fvm flutter test` |
| Cobertura | `fvm flutter test --coverage` (ver [`docs/COVERAGE.md`](docs/COVERAGE.md)) |

**Probar el offline en web:** serví la build release, navegá algunas páginas y abrí un detalle. Después, en DevTools › Network › Offline, recargá `/#/pokemon/25`: tiene que verse el detalle guardado con la franja de "Sin conexión".

### Tests de punta a punta (Playwright)

En `e2e/` hay un harness con dos niveles, más el estático de `flutter test` (D19):

```bash
tool/build_web.sh --dart-define=E2E=true   # build con semántica activada
cd e2e && npm ci && npx playwright install chromium
npm test                                   # nivel 2: smoke, CSP y CU-001 a CU-010, incluido offline
```

El **nivel 3** es un agente con LLM que recorre los casos de uso como un usuario y deja un veredicto con video en `e2e/out/report.html`. Lee la configuración de las variables de entorno `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL` (ver [`e2e/.env.example`](e2e/.env.example)) y no carga ningún archivo. Instrucciones en [`e2e/README.md`](e2e/README.md).

Se corrió cuatro veces con un modelo local (Qwen 35B), arreglando el harness entre corridas. Mejor resultado: 6 de 10 casos en PASS. Los 3 BLOCKED explican qué herramienta les faltó (scroll, ver la red, ver la pantalla), y CU-010 quedó pendiente. Ningún resultado marcó un bug de la app. No es un gate de CI: es una regresión exploratoria para correr fuera de horario (D45). El detalle y los próximos pasos están en [`e2e/README.md`](e2e/README.md#nivel-3-resultados-y-próximos-pasos-d45).

## Estructura

```
lib/
  app/                    # bootstrap (inyección de dependencias), router, tema, colores, conectividad
  core/                   # sin lógica de negocio: red, caché, errores, formato, layout, color
  features/pokedex/
    domain/               # entidades, Resource<T>, PokemonRepository (Dart puro)
    data/                 # DTOs, fuentes remota y local, loader de caché, repositorio
    presentation/         # Cubits, páginas (contenedor + vista pura) y widgets
test/                     # espejo de lib/, con fixtures reales de la PokéAPI y goldens
e2e/                      # Playwright (niveles 2 y 3) y casos de uso
specs/001-…/              # spec, plan, contratos, modelo de datos y tareas (Spec Kit)
docs/                     # decisiones (D1–D45), ADRs, glosario, uso de IA, mediciones, mockups
```

## Decisiones (respuestas del challenge)

Cada decisión tiene su contexto y las alternativas descartadas en [`docs/DECISIONS.md`](docs/DECISIONS.md). Abajo, el resumen.

### Arquitectura y escalabilidad

Hay tres capas por feature (`domain`, `data` y `presentation`) y la regla de dependencias apunta hacia adentro:
- `domain` es Dart puro: no importa Flutter, `dio` ni `hive`.
- Los Cubits dependen de la **interfaz** `PokemonRepository`, nunca de las fuentes.
- El repositorio expone `Stream<Resource<T>>` (D22). Así, "primero lo guardado, después lo remoto" es un flujo de datos y no un caso especial en la UI.

Las dependencias se arman en un solo lugar, `bootstrap.dart`, con `RepositoryProvider` y `BlocProvider` y sin service locator (D25). Eso hace explícito el grafo y deja inyectar fakes en los tests.

Para crecer, una feature nueva (búsqueda, favoritos) es otra carpeta en `features/` que reusa `core/`: el cliente HTTP, la caché genérica, los errores tipados y el layout.

La web comparte todo el código con mobile:
- `hive_ce` funciona en mobile y en web, con IndexedDB (ADR 0001).
- Las URLs usan `#` para que la recarga sin red funcione con el service worker (ADR 0002).

### Trade-offs por el timebox de 1 día

- **Sin generación de código:** no se usa freezed ni adapters de Hive. Los estados son clases selladas con Equatable, y la caché guarda mapas JSON versionados. Se escribe un poco más a mano, pero no hay `build_runner` en el ciclo.
- **Política de caché propia** sobre `dio` (vigencia por `Cache-Control`, ETag en mobile), en lugar de un interceptor de terceros. Es más código, pero el comportamiento queda testeado escenario por escenario (D12).
- **El fin del catálogo está fijo en el #1025.** Las variaciones (#10001 en adelante) quedaron como pendiente opcional (D9).
- **Textos de la interfaz en español e inglés** con `gen-l10n` (D39). Los nombres de las habilidades se muestran como los da la API, sin traducir (D5).
- **Pendientes por tiempo:** master-detail en pantallas anchas y "mostrar variaciones". Están documentados como baja prioridad.
- **Validación en dispositivos:**
  - **Tests:** la verificación fuerte está en los unitarios, de widgets, goldens y E2E en Chrome.
  - **Android:** se probó en un Xiaomi Redmi Note 13 Pro+, en profile y en release.
  - **iOS:** se probó en el simulador y en un iPhone 11, en profile.
  - **Mediciones:** están en [`docs/MEASUREMENTS.md`](docs/MEASUREMENTS.md).

### Gestión de estado y side-effects

El flujo es **UI → Cubit → repositorio → loader de caché → fuentes local y remota**, y de vuelta como estados.

- **Estados sellados por pantalla** (D23): `ListLoading`, `ListLoaded`, `ListEmpty` y `ListError`, y sus equivalentes en el detalle. Nada de `bool isLoading` sueltos que se contradigan. "Cargar más" y "refrescando" son subestados de `ListLoaded`.
- **Los side-effects viven en los Cubits:** paginar, reintentar y refrescar. Los futures que devuelven se completan siempre, incluso si se cancelan, porque el gesto de refresco los espera.
- **Vistas puras + contenedores:** `PokemonListView` y `PokemonDetailView` reciben el estado y callbacks, sin leer el Cubit (D24). Por eso se testean y se fotografían (goldens) con estados armados a mano.
- **La conectividad es un estado de la app aparte** (`ConnectivityCubit`). Combina el plugin de red con el resultado real de las consultas: un interceptor de `dio` avisa si hubo respuesta o si falló la red (D14, D34).

### Offline y caché

- **Qué se guarda:** las páginas vistas (clave `offset:{n}`) y los detalles abiertos (clave `id:{n}`). El detalle se guarda recortado: sin `moves`, que pesan el 93 % del JSON.
- **Cómo se versiona:** cada entrada lleva `schemaVersion`, `fetchedAt`, `maxAgeSeconds` y, en mobile, `etag`. Las cajas llevan un sufijo de versión (`pokedex_pages_v1`). Si el formato cambia, se abren cajas nuevas.
- **Cómo se invalida:** la vigencia sale del `Cache-Control: max-age` de la API (24 h).
  - **Vigente:** se muestra sin consultar.
  - **Vencido, o la persona refrescó:** se muestra lo guardado y se revalida. Un 200 reemplaza y guarda; un 304 renueva `fetchedAt`.
  - Las consultas en curso no se repiten.
- **Conflictos:** la API es de solo lectura, así que **siempre gana el remoto** y no hay merge.
- **Robustez** (D35):
  - Una entrada corrupta o de otra versión se borra y se sigue como si no hubiera nada.
  - Si el almacenamiento falla, por ejemplo con IndexedDB bloqueado, la app sigue sin caché.
- **El aviso sin conexión depende del estado de la red, no de si hubo consulta** (D2). Con datos vigentes y sin red, la franja aparece igual.

### Flutter Web

- **Responsive** (D6, D44): cortes en 600, 840 y 1200 px, según las guías de Material 3. Las columnas de la grilla salen del ancho disponible, con tarjetas de al menos 300 px: 1 en teléfono, 2 a 700 px y 3 desde 1024 px. En horizontal hay más columnas y el detalle pasa a dos columnas. Al rotar, el listado se reancla en la misma fila.
- **Navegación:**
  - `go_router` con URLs `/#/` y `/#/pokemon/:id`.
  - La URL refleja el detalle también al navegar desde el listado; hizo falta `optionURLReflectsImperativeAPIs`.
  - Funcionan el botón atrás y adelante y los links directos.
- **Interacción de escritorio:** hover, foco visible y teclado (Enter/espacio) en las tarjetas, cursor de mano, y scroll con rueda también sobre los márgenes.
- **Performance:**
  - Para las imágenes no hay pedidos extra (no hay N+1): el id sale de la URL del listado y la imagen se arma con la URL del repo de sprites.
  - El color de cada Pokémon se calcula una vez por sesión, desde la miniatura que ya está cargada. Lleva ~1 ms por imagen.
- **Seguridad y offline:**
  - CSP estricta: solo `self`, `pokeapi.co` y `raw.githubusercontent.com`. Un test E2E falla ante cualquier violación o pedido a otro host.
  - Las fuentes van embebidas y CanvasKit se sirve del mismo origen, así que no hay CDN.
  - **Hallazgo:** sin `fontFamily: 'Roboto'` en el tema, en macOS/iOS el motor bajaba Noto Sans Symbols de Google Fonts para letras como "é". Lo detectó el test de CSP.
- **Limitaciones:**
  - En web el ETag no es legible por CORS, así que un refresco forzado manda `Cache-Control: no-cache` para saltear la caché HTTP del navegador (D46).
  - CanvasKit pesa en la primera carga; después la cachea el service worker.
  - No hay SEO.
  - El cálculo de color corre en el hilo principal: se mitiga calculando una tarjeta a la vez, a medida que aparece.

### Calidad: 3 decisiones de código limpio

1. **Estados y errores tipados.** Clases selladas para los estados y `Failure` sellado (`NetworkFailure`, `NotFoundFailure`, `UnexpectedFailure`). El compilador obliga a cubrir cada caso en la UI, y la UI traduce cada error a un mensaje humano con "Reintentar".
2. **Un solo algoritmo de caché, genérico y testeado aparte.** `CachedResourceLoader<T>` recibe funciones (leer, escribir, consultar, convertir y el reloj). Páginas y detalles usan el mismo código, y sus escenarios se prueban sin red ni Hive: vigente, vencido, 304, sin red con y sin caché, 404, caché dañada y refresco forzado.
3. **Vista pura + contenedor y dependencias inyectadas.** Las vistas no conocen los Cubits; los Cubits no conocen las fuentes; el reloj, la conectividad y el color se inyectan. Así los goldens y los tests de widgets arman cualquier estado sin red.

### Testing

- **Unitarios:**
  - DTOs con **fixtures reales** de la PokéAPI.
  - Política de vigencia y `parseMaxAge`.
  - Los escenarios del loader de caché.
  - Extracción de ids, formato de números, unidades y antigüedad.
  - Fuente local con Hive en un directorio temporal.
  - Helper de color con contraste AA para los 18 tipos.
- **Cubits** con `bloc_test`: paginación, fin de lista, errores, reintentos, refresco, el dato repetido sin red y la conectividad.
- **Widgets:** cada estado del listado y del detalle, la franja, el refresco, los layouts por ancho y las rutas (link directo, atrás/adelante, id inválido).
- **Goldens:** listado vacío, con datos, con error y con franja sin conexión, y detalle con datos y "no encontrado", en 390 y 1280 px.
- **E2E (Playwright, sobre la build release):**
  - smoke;
  - CSP;
  - los 10 casos de uso, incluido el offline real con `setOffline` y la recarga sin red.
- **E2E nivel 3 (agente con LLM):** 6 de 10 casos en PASS, como regresión exploratoria y no como gate (D45).
- **Números:**
  - **Tests:** 439 con `flutter test` y 45 con Playwright.
  - **Cobertura de líneas:** 97,7 % en total, con `domain` y `data` al 100 % ([`docs/COVERAGE.md`](docs/COVERAGE.md)).
- **Mediciones de los criterios de éxito** ([`docs/MEASUREMENTS.md`](docs/MEASUREMENTS.md)):
  - **En web:**
    - primera página en 580 ms;
    - menos de 27 KB y una sola consulta por página;
    - recarga sin red en unos 540 ms.
  - **Sin red, abriendo la app en frío:** listado en 898 ms en el Redmi y en 450 ms en el iPhone 11.
  - **Scroll en build profile:** 458 de 460 cuadros dentro de los 16,7 ms en el Redmi, y 328 de 329 en el iPhone 11.
- **Lo primero que agregaría:**
  1. `integration_test` en dispositivos reales para el offline en mobile.
  2. Automatizar en CI las mediciones que hoy se hicieron a mano (60 fps y arranque sin red).
  3. Una auditoría de accesibilidad automatizada.
  4. Tests de layout que midan lo dibujado y no los parámetros. Un círculo corrido 4 px pasó los tests y lo encontró una persona en el teléfono.

### Git

- **Conventional Commits** en inglés e imperativo (`feat(list): …`, `fix(detail): …`, `test(goldens): …`), con **un commit por tarea** de `tasks.md`.
- El trabajo va en una rama de feature (`001-pokedex-list-detail-offline`). Cada PR chico sale de ahí y vuelve con merge commit. El objetivo era menos de 400 líneas, con un máximo de 500 sin contar lo generado (D29).
- Cada PR tiene en GitHub la revisión de un agente como comentario.
- Al final, la feature se mergea a `main`.
- Un hook de pre-commit corre `gitleaks`. Los hooks del agente bloquean leer secretos, `--no-verify` y los push forzados.

### Pendientes (top 5, priorizados)

1. **Nivel 3 del E2E** (D45): herramienta de scroll, visión (un modelo con visión que reciba las capturas) y lectura de la red. Con eso pasarían los 3 casos BLOCKED y CU-010. Después, una corrida con un modelo más capaz para comparar.
2. **Master-detail desde 1200 px:** lista y detalle lado a lado en escritorio.
3. **"Mostrar variaciones":** megas y formas regionales (#10001 en adelante), como opción.
4. **Habilidades traducidas:** hoy se muestran como las da la API. Traducirlas pide una consulta a `/ability` por cada una.
5. **Ajustes finos:**
   - grises en el cálculo de color (D32);
   - datos de depuración en los `Failure` (D36);
   - unificar el pulso de los esqueletos y el adapter falso de los tests, que están duplicados.

## Seguridad

- **CSP declarada en `web/index.html` y verificada por E2E.** Usa `'wasm-unsafe-eval'` solo para CanvasKit y `'unsafe-inline'` solo en estilos.
- **Validación de entradas:** el id de la ruta se valida antes de consultar, los ids del listado se validan con regex y rango, y una respuesta que no cumple el contrato da `UnexpectedFailure`.
- **El log de red es solo de debug** (`kDebugMode`) y no registra datos sensibles.
- **Sin secretos en el repo:** gitleaks en pre-commit. La clave del LLM de E2E se pasa por variables de entorno y nunca se loguea.

## Uso de IA

El proyecto se hizo con Claude Code, con un proceso explícito:
1. **Spec Kit + grill:** spec → plan → tareas, con cada decisión de arquitectura validada por mí.
2. **Implementación:** Haiku implementa cada ficha y Sonnet revisa cada PR. Un agente coordinador integra, prueba en el navegador y escala solo lo que pide una decisión.

El detalle está en [`docs/AI_USAGE.md`](docs/AI_USAGE.md): qué se verificó a mano y los errores de los agentes que se detectaron y cómo.
