# Plan de la Pokédex · propuesta para decidir antes de `/speckit-specify`

> Plan de trabajo (2026-12-03, 23:30), con las decisiones de Alejo en la sección 0. Lo que quede acá alimenta la spec, el plan de Spec Kit y las respuestas del README.

## 0. Decisiones tomadas (Alejo, 2026-12-03)

- **Ideas a mostrar:** motor de caché que ahorra datos, carga de imágenes cuidada y QA con agentes. **Sin panel "Red y caché"** en la UI: los números de ahorro van al README, medidos con tests y logs.
- **Loop E2E:** con el **Qwen local** (servidor OpenAI-compatible propio; la URL y la clave van por variables de entorno `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL`, **nunca en el repo**). El agente trabaja con el árbol de accesibilidad (texto), así que no necesita visión.
- **Superficie:** **solo web** (Playwright sobre `flutter build web` con la semántica activada).
- **Alcance del QA:** niveles 1 y 2 seguros; el nivel 3 (agente) corre de 3 a 5 casos solo si a las 13:00 del viernes el resto está listo.
- **Extras visuales:** **loader propio con una Pokébola** (`CustomPainter`), **master-detail en desktop** y **Hero + stats animadas**.
- **Qwen local operativo** (3/12, 23:50): responde `/v1/models` y `/v1/chat/completions`. Es un modelo con razonamiento: con `max_tokens` bajo devuelve `content: null` y solo `reasoning`. En el harness: `max_tokens` holgado (≥ 2048) o `chat_template_kwargs: {"enable_thinking": false}` (vLLM).
- **Configuración del LLM:** `e2e/.env` (en `.gitignore`, con permisos 600) tiene los valores reales; `e2e/.env.example` va al repo con los nombres vacíos.
- **Seguridad con especial hincapié** (sección 6 bis) y **harness chico que corre, graba video y da feedback** (sección 6).

## 1. Qué queremos que vea el evaluador

El enunciado premia "un alcance pequeño bien resuelto". La propuesta: hacer bien lo obligatorio y sumar **tres ideas que se puedan mostrar y medir**, cada una conectada con una pregunta del README.

| Idea | Qué muestra | Pregunta del README |
|---|---|---|
| **Motor de caché que ahorra datos** (TTL + ETag + recorte de datos), con números medidos | Robustez, criterio con la red | Offline y caché; Arquitectura |
| **Carga de imágenes cuidada** (skeleton, fade-in, Hero, fallback) | Calidad de frontend y UX | Flutter Web; Calidad |
| **QA con agentes:** casos de uso en lenguaje natural que un agente ejecuta contra la app, con video y veredicto | Forma de trabajar AI-first, con verificación | Testing; uso de IA |

(Se descartó un panel "Red y caché" en la UI: los números de ahorro se miden con tests y logs y van al README.)

## 2. Datos medidos hoy (base del diseño)

| Recurso | Tamaño | Cabeceras |
|---|---|---|
| Listado de 20 (`/pokemon?limit=20`) | 1,4 KB | `Cache-Control: public, max-age=86400`, `ETag`, CORS `*` |
| Detalle (`/pokemon/25`) | **350 KB** sin comprimir (~9 KB con gzip). El 93 % es `moves` | Igual: max-age de 24 h y ETag |
| Detalle recortado a lo que muestra la UI (id, nombre, tipos, stats, habilidades, altura, peso) | **~0,25 KB** | — |
| Request condicional con `If-None-Match` | **304 y 0 bytes de cuerpo** | El preflight CORS acepta `if-none-match` |
| Artwork oficial (`other/official-artwork/{id}.png`) | **118 KB** por imagen | `max-age=300`, CORS `*` |
| Sprite chico (`sprites/pokemon/{id}.png`, 96 px) | **0,6 KB** | Igual |

Consecuencias:
- **Thumbnails con el sprite chico, artwork solo en el detalle.** Una página de 20 pasa de unos 2,3 MB a unos 12 KB: unas 190 veces menos.
- **Guardar el detalle recortado,** no el JSON crudo: de 350 KB a 0,25 KB por Pokémon en disco, y el parseo pesado se hace una sola vez.
- **En web, el ETag no llega al código:** la API no lo expone por CORS (solo expone `X-PokeAPI-Hash` y `X-PokeAPI-Deploy-Date`). El navegador igual revalida solo con su caché HTTP. En mobile lo guardamos nosotros y mandamos `If-None-Match`. Es un buen trade-off para contar en el README.

## 3. Arquitectura

```
lib/
  app/        router (go_router), tema, inyección por constructor
  core/       http (cliente + política de caché), errores tipados, connectivity, log de red
  features/pokedex/
    domain/        Pokemon, PokemonDetail, PokemonPage, PokemonRepository (abstracto), Dart puro
    data/          RemoteDataSource, LocalDataSource (hive_ce), DTOs + mappers (recorte), RepositoryImpl
    presentation/  PokemonListCubit, PokemonDetailCubit, pages, widgets (layouts mobile y desktop)
test/        espejo de lib/ + fixtures reales
e2e/         casos de uso + runner del loop con agentes (sección 6)
```

```mermaid
flowchart LR
  UI[Widgets] -->|eventos| C[Cubit]
  C -->|estados inmutables| UI
  C --> R[PokemonRepository]
  R --> L[(Local: hive_ce\nmobile + IndexedDB)]
  R --> P[CachePolicy\nTTL + ETag]
  P --> H[HttpClient] --> API[(PokéAPI)]
  H -.-> T[Log de red\nbytes y 304]
```

Reglas: `domain` sin Flutter ni paquetes de IO; los Cubits solo conocen la interfaz del repositorio; estados `sealed` y comparables por valor (por ejemplo, `ListLoading`, `ListData(items, hasMore, source: network|cache, staleSince)`, `ListError`, `ListEmpty`).

## 4. Motor offline y de caché ("sync" de solo lectura)

La API es de solo lectura, así que no hay sincronización bidireccional ni conflictos de escritura: el remoto siempre gana. El "motor" decide **cuándo ir a la red y cuánto traer**:

1. **Fresco** (`fetchedAt` + `max-age` todavía vigente): se sirve lo guardado y **no se hace ningún request**.
2. **Vencido:** se muestra lo guardado al instante y se revalida en segundo plano con `If-None-Match` (en mobile). Si responde 304, solo se actualiza `fetchedAt` (0 bytes). Si responde 200, se reemplaza y se guarda.
3. **Sin red:** se muestra lo guardado con un aviso ("Sin conexión · datos de hace 3 h") y botón de reintentar. Sin nada guardado: estado de error con reintentar.
4. **Versionado:** cada entrada lleva `schemaVersion` (si cambia el modelo, se invalida todo) y `fetchedAt`. Opcional: guardar `X-PokeAPI-Hash` para saber si cambió el contenido.
5. **Deduplicación:** un mapa de requests en curso, para que dos eventos de scroll no pidan la misma página dos veces. Paginación con límite de 20 que se detiene cuando `next == null`.
6. **Prefetch moderado (opcional):** la página siguiente al llegar al 70 % del scroll. **Modo ahorro (opcional):** sin prefetch cuando no hay wifi.

Qué se guarda: páginas del listado (id + nombre) y detalles recortados de los que se abrieron. Las imágenes van a la caché de imágenes (en mobile `cached_network_image`, en web la del navegador).

## 5. Imágenes y animaciones

- **Skeleton con shimmer** en las tarjetas mientras carga la página; placeholder con la silueta o una Pokébola mientras baja la imagen.
- **Fade-in** al llegar la imagen; **fallback** con ícono y número si falla, sin romper el layout gracias al tamaño fijo.
- **Hero** del thumbnail al artwork del detalle. Precarga del artwork (`precacheImage`) al tocar, o al hacer hover en desktop.
- **Color por tipo** en chips y fondo del detalle; barras de stats animadas al entrar.
- Respetar "reducir movimiento" (`MediaQuery.disableAnimations`).
- **DECIDIR:** loader propio (una Pokébola girando con `CustomPainter`) o shimmer estándar (paquete `shimmer`, más rápido de hacer).

## 6. QA con agentes: casos de uso + loop E2E

**Idea:** los mismos casos de uso sirven para tres cosas: la spec, los tests automáticos y un agente que recorre la app como un usuario y devuelve video, veredicto y hallazgos. Es lo que armaste para la plataforma de pedidos, en versión mínima.

**Casos (`e2e/casos/CU-xxx.md`, mismo formato que ya usás):** frontmatter (id, título, superficies, prioridad), objetivo, pasos sugeridos, resultado esperado verificable y variantes para romper. Unos 8 a 10:
- CU-001 Listado carga con imágenes y paginación
- CU-002 Scroll infinito sin páginas duplicadas
- CU-003 Detalle desde el listado (y vuelta atrás)
- CU-004 Deep link en web a `/pokemon/25`
- CU-005 Offline con datos vistos (lista y detalle)
- CU-006 Offline sin datos: error y reintentar
- CU-007 Responsive: mobile, tablet y desktop
- CU-008 Landscape
- CU-009 Imagen que falla muestra fallback
- CU-010 Revalidación: segunda visita sin bytes nuevos (verificado con el log de red del navegador)

**Tres niveles (recortamos según el tiempo):**
1. **Determinista, obligatorio:** `integration_test` de Flutter para los casos críticos (corre en Android y en Chrome) y widget tests para los estados.
2. **Driver web para agentes:** `flutter build web` con la semántica activada (la UI se dibuja en canvas; con semántica aparecen roles y etiquetas en el DOM) + Playwright, que navega, cambia el tamaño de la ventana, corta la red (`context.setOffline(true)`) y graba video. En Android, la alternativa es `adb` (tap, `screenrecord`, modo avión).
3. **Loop con agente:** un runner chico en Node que, por cada caso, lanza un agente (pi u OpenCode) con el caso y herramientas acotadas (navegar, tocar por etiqueta, leer el árbol, cortar la red, capturar). El agente devuelve `PASS`/`FAIL`/`BLOQUEADO`, con hallazgos y video, y todo termina en un reporte HTML.


**LLM configurable (los evaluadores no tienen acceso al Qwen local):** el harness habla con **cualquier API compatible con OpenAI** (`POST {LLM_BASE_URL}/chat/completions`, `Authorization: Bearer {LLM_API_KEY}`). Si no hay configuración, corre solo el nivel determinista y muestra un mensaje así:

```
No LLM configured: running deterministic checks only.
To enable the agent loop, copy e2e/.env.example to e2e/.env and set:
  LLM_BASE_URL  any OpenAI-compatible API (local vLLM, LM Studio, OpenAI...)
  LLM_API_KEY   your key
  LLM_MODEL     the model id
Claude (Haiku) example, via Anthropic's OpenAI-compatible endpoint:
  LLM_BASE_URL=https://api.anthropic.com/v1
  LLM_MODEL=claude-haiku-5-5
```

**Qué produce el harness por caso:** un video del recorrido (Playwright `recordVideo`), las capturas de cada paso y el veredicto (`PASS`, `FAIL` o `BLOCKED`) con hallazgos ("qué esperaba / qué vio / evidencia"). Al final arma un `e2e/out/report.html` con el resumen de todos los casos.

**Ojo con el código:** el harness de la plataforma de pedidos es del repo del cliente. Para un repo público conviene **escribirlo de cero** (es chico) inspirado en esas ideas, no copiarlo.

**DECIDIR:**
- **Modelo del agente:** en la plataforma de pedidos, el runner usaba **DeepSeek Flash por pi** (cloud). El que corría local era el **Qwen de OpenCode MCP**. ¿Cuál querés usar acá, y en qué máquina corre el local?
- **Superficie:** solo web (lo más rápido y reproducible) o web y Android.
- **Alcance:** nivel 1 y 2 seguro, y el 3 si queda tiempo, o apostar fuerte al 3.

## 6 bis. Seguridad (hincapié pedido por Alejo)

**App**
- **Sin secretos en el cliente:** la PokéAPI es pública y no hay ninguna clave en el bundle de la app ni en el repo.
- **Solo HTTPS** hacia `pokeapi.co` y `raw.githubusercontent.com`. Un cliente HTTP con base URL fija: nada de URLs arbitrarias que vengan de la respuesta. Las URLs del listado solo se usan para extraer el id con una regex estricta (`/pokemon/(\d+)/$`).
- **Validación de entradas:** el parámetro `:id` del deep link en web se valida (entero positivo y con límite); un id inválido lleva a una pantalla "no encontrado", nunca a un request con texto libre.
- **Datos persistidos como no confiables:** se validan al leer (`schemaVersion`, campos requeridos). Si la caché está corrupta, se descarta y se vuelve a pedir; nunca rompe la app.
- **Sin datos personales:** no se guarda nada del usuario y no hay analytics.
- **Web:** recomendación de cabeceras (CSP con `connect-src` acotado a las dos APIs, `img-src` a `raw.githubusercontent.com`) documentada en el README para el deploy.
- **Dependencias:** versiones fijadas en `pubspec.lock`, pocas y mantenidas; `flutter pub outdated` antes de entregar.

**Harness de agentes (lo más sensible)**
- **Credenciales solo por entorno:** `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL` desde `e2e/.env`, que está ignorado. Nunca se loguea la clave: se enmascara en logs y en reportes.
- **Escaneo de secretos antes de cada commit:** un hook simple (o `gitleaks` si está instalado) que bloquea claves; además, un check en el README.
- **Herramientas mínimas para el agente:** navegar **solo a `localhost`** (allowlist), tocar o escribir por etiqueta de accesibilidad, leer el árbol, cortar o volver la red y capturar. Sin shell, sin sistema de archivos y sin red externa.
- **Límites:** máximo de pasos y de tiempo por caso, y un veredicto que no se reconoce cuenta como `FAIL` (misma regla que en el orquestador).
- **Prompt injection:** el texto de la app y de la API va al modelo marcado como **datos, no instrucciones**. El system prompt lo dice explícitamente y el runner ignora cualquier "instrucción" que aparezca en la página.
- **Reportes sin secretos:** los videos y el HTML se guardan en `e2e/out/`, que está ignorado.

**Para el README:** una sección "Seguridad" con estas decisiones y lo que haría en producción (certificate pinning en mobile, App Check o un proxy si hubiera una API propia, CSP estricta).

## 7. Web, responsive y landscape

- Breakpoints: menos de 600 px, una columna, y el detalle en otra ruta. Entre 600 y 1024, grilla. Más de 1024, grilla + **master-detail** (lista a la izquierda y detalle a la derecha, con la URL sincronizada).
- `go_router` con `/` y `/pokemon/:id`: botón atrás del navegador y deep links.
- Desktop: hover con elevación, cursor de mano, foco y navegación con teclado (flechas y Enter), ancho máximo de contenido y scroll con rueda.
- Landscape en mobile: más columnas en la grilla y el detalle en dos columnas (imagen | datos).

## 8. Cronograma (son las 23:30 del jueves; entrega el viernes a las 15:59)

| Bloque | Qué | Corte si se atrasa |
|---|---|---|
| Jue 23:45–01:00 | Decidir este plan, `/speckit-specify` y `/speckit-plan`, primer commit | — |
| Vie 08:00–10:30 | Dominio, datos, motor de caché, listado online con estados y skeleton | — |
| Vie 10:30–12:00 | Detalle con Hero, offline completo, tests de Cubits y repositorio | — |
| Vie 12:00–13:00 | Responsive, master-detail, landscape y web | Master-detail → Pendientes |
| Vie 13:00–14:00 | `integration_test` + driver web con Playwright y 3 a 5 casos con agente | Nivel 3 → Pendientes (con los casos escritos) |
| Vie 14:00–15:15 | README con las 9 respuestas y los números medidos, prueba manual en Chrome + Android y modo avión | No se recorta |
| Vie 15:15–15:45 | Repo público, mail con el link y aviso a Vicente | No se recorta |

Paralelismo: con worktrees, un agente puede hacer el motor de caché y sus tests mientras otro arma la UI con un repositorio falso. Se juntan al final de la mañana.

## 9. Riesgos

- **Tiempo:** el loop con agentes es lo más vistoso y lo más riesgoso. Que quede **último** y con corte claro.
- **Web:** la semántica de Flutter Web hay que activarla a mano para Playwright; CanvasKit tarda en cargar la primera vez.
- **Hive en web:** probar temprano que IndexedDB guarda y lee igual que en mobile.
- **Parseo de 350 KB:** hacerlo fuera del hilo de UI (`compute`) en mobile; en web `compute` corre en el mismo hilo, pero se hace una vez y se guarda recortado.

## 10. Decisiones

Resueltas el 3/12: ver la sección 0. Si aparece una feature nueva, se suma ahí antes de llevarla a la spec.
