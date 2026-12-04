# Decisiones

Formato: **contexto → decisión → alternativa descartada (y por qué)**. Una entrada por decisión relevante; alimenta el README. Las decisiones difíciles de revertir tienen además un ADR en `docs/adr/`, enlazado desde su entrada. Todas las toma Alejo; el agente propone.

## D1 · Pulido visual y master-detail: opcionales y al final

- **Contexto:** `docs/PLAN.md` había elegido master-detail en desktop, loader propio con una Pokébola, Hero y estadísticas animadas. El enunciado pide solo dos layouts y valora más un alcance chico bien resuelto.
- **Decisión:** son opcionales y van después de P1 a P4, solo si queda tiempo. Antes de empezarlos se define su alcance en una ronda de grill propia. El master-detail también entra acá: sin él, desde 840 px la grilla tiene más columnas y el detalle se abre en su propia pantalla.
- **Descartado:** una historia P5 con criterios fijados desde ahora (compromete tiempo antes de saber cuánto queda) y subirlos a requisitos de P1 y P2.
- **Origen:** grill de la spec, rondas 1 y 2 (4/12).

## D2 · Caché con vigencia y aviso de conexión aparte

- **Contexto:** `CLAUDE.md` pedía revalidar siempre al abrir; `PLAN.md` y la spec, no consultar mientras el dato está vigente. Con lo segundo, sin red y con datos vigentes, la app no se enteraba de que estaba offline y no avisaba.
- **Decisión:** se respeta la vigencia que declara el servicio (24 h), y el aviso "Sin conexión, datos descargados hace XX horas" se muestra según el estado de red del dispositivo, aunque no haga falta consultar. Si un dato se pudo traer o no lo sigue diciendo el resultado de la consulta.
- **Descartado:** avisar solo cuando falla una consulta (con datos vigentes, el modo offline no se nota) y revalidar siempre (una consulta por pantalla, contra la idea de ahorrar datos).
- **Abierto:** cómo se detecta el estado de red se decide en la ronda de arquitectura.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D3 · Offline en web incluye recargar la página

- **Contexto:** `flutter build web` (3.35.7) genera por defecto un service worker *offline-first* que cachea la app. `flutter run -d chrome` no lo usa, y CanvasKit se baja de un CDN que ese service worker no cachea.
- **Decisión:** es requisito que, en la build release, recargar sin red muestre la app y los datos guardados. El README explica cómo probarlo.
- **Descartado:** offline en web solo con la app ya abierta, porque "DevTools en Offline y recargar" es lo primero que prueba un evaluador.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D4 · Los criterios de éxito se miden en dispositivos reales

- **Contexto:** la spec promete tiempos, consumo de datos y fluidez; un número que no se midió es un riesgo en la entrevista.
- **Decisión:** se mantienen todos y se miden. La fluidez (SC-009) se mide en un Xiaomi Redmi Note 13 Pro+ (y en un iPhone 11), al final del trabajo.
- **Descartado:** bajar SC-009 a "sin trabas visibles" o quitar los criterios de tiempo.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D5 · Ajustes de alcance: entra deslizar para refrescar y la CSP

- **Contexto:** el agente propuso una lista de pendientes para no preguntar lo que no es crítico.
- **Decisión:**
  - Deslizar para refrescar pasa a ser requisito. Es la forma de forzar datos frescos cuando lo guardado sigue vigente (D2). Va en el listado y en el detalle; en el listado trae de nuevo la primera página y arma la lista desde ahí. Sin red, los datos quedan y se ve el aviso, sin error. En web y escritorio, donde el gesto no existe con mouse, es un botón "Refrescar" en la barra superior (ronda 2, Q7, y ronda 3).
  - La web declara una política de seguridad de contenido (CSP). El mecanismo se define en la ronda de arquitectura.
  - Quedan fuera: traducir los nombres de habilidades y el deploy público de la web.
  - Siguen como pendientes: precargar la página siguiente y el modo ahorro, la navegación con flechas y el refresco automático al volver la red.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D6 · Valores por defecto, respaldados por guías

- **Contexto:** no hay Figma, y la spec había tomado valores por su cuenta. Dos agentes investigaron buenas prácticas con fuentes (Material 3, Flutter, NN/g, MDN, la propia API) y el agente principal verificó los datos de la API.
- **Decisión:**
  - **Layout:** cortes de Material 3 en 600, 840 y 1200 px. La grilla se arma por ancho de tarjeta (unos 200 px), sin una cantidad fija de columnas. Ancho máximo de 1200 px, y el texto del detalle a unos 70 caracteres por línea.
  - **Listado:** páginas de 30. La siguiente se pide al llegar al ítem 20 de cada 30 (a 10 del final de lo cargado), con un indicador sutil al pie.
  - **Carga del detalle:** lo ya conocido más un esqueleto de las secciones que faltan, con una animación sutil que se vuelve estática si el sistema pide reducir movimiento.
  - **Aviso sin conexión:** franja fija debajo de la barra superior. La antigüedad se escribe "recién", "hace N minutos", "hace N horas", "ayer", "hace N días", o una fecha si pasan más de 7 días. En el listado se usa la de la página más vieja que está cargada (ronda 2, Q8).
  - **Red:** 10 s para conectar y 15 s sin recibir datos; pasado eso, cuenta como sin conexión.
  - **Unidades:** m y kg, con un decimal y coma ("0,4 m", "6,0 kg").
  - **Idioma:** la interfaz en español. Tipos y estadísticas salen de una tabla fija armada con los nombres en español que publica la API; las habilidades se muestran tal como las entrega la API (D5).
  - **Catálogo:** el listado termina en el #1025, la última de las 1025 especies. La API lista después 326 variaciones (#10001 a #10326) que repiten especies con números que no son de Pokédex; mostrarlas es opcional (D9).
- **Descartado:** los cortes en 600 y 1024 px (el 1024 no aparece en ninguna guía), las páginas de 20 (no llenan una grilla de escritorio) y un esqueleto sin animación (Alejo prefiere que la carga se note).
- **Origen:** grill de la spec, ronda 3 y cierre (4/12).

## D7 · Fuentes incluidas en la app

- **Contexto:** por defecto, Flutter web descarga sus fuentes de Google al iniciar. Eso rompe la recarga sin red (D3) y obliga a abrir la CSP (D5) a un dominio más.
- **Decisión:** se usa una selección chica de fuentes incluidas en la app; nada se descarga al iniciar. La familia se eligió en la ronda de arquitectura (D15).
- **Descartado:** el paquete `google_fonts` y las fuentes que descarga el motor web, porque dependen de internet cada vez que la app arranca.
- **Origen:** Alejo, en la respuesta a la ronda 2 (4/12).

## D8 · Escuchar los cambios de red y avisar al reconectar

- **Contexto:** D2 ya necesita conocer el estado de red para mostrar el aviso sin conexión.
- **Decisión:** la app escucha los cambios de red. Al volver la conexión, la misma franja del aviso pasa a decir "Conexión restablecida" con un botón "Actualizar", y desaparece cuando la persona actualiza o refresca. Nada se reemplaza sin que la persona lo pida.
- **Descartado:** que el aviso solo desaparezca al reintentar o navegar (la reconexión no se nota) y un snackbar aparte (dos lugares para el mismo estado).
- **Origen:** Alejo, en la respuesta a la ronda 3 (fila 10) y en el cierre del grill (4/12).

## D9 · "Mostrar variaciones", de baja prioridad

- **Contexto:** el listado de la API trae, después del #1025, 326 variaciones (megaevoluciones, formas regionales, Gigamax, disfraces) con números desde el #10001. Mezcladas con las especies confunden: saltos de numeración y la misma especie repetida (Pikachu, 16 veces más).
- **Decisión:** por defecto el listado termina en el #1025. Una opción "Mostrar variaciones" que pida solo lo que viene después del #1025 queda como baja prioridad, si queda tiempo.
- **Descartado:** listar las 1351 entradas tal como vienen, y cambiar al endpoint de especies (el enunciado exige `/pokemon` para el listado).
- **Origen:** Alejo, cierre del grill de la spec (4/12).

## D10 · Preparada para traducirse, entregada en español

- **Contexto:** la API publica nombres en 12 idiomas, pero la interfaz hay que traducirla a mano, y traer los nombres de Pokémon traducidos cuesta una consulta por Pokémon.
- **Decisión:** es requisito que la app esté preparada para traducirse desde el primer día: los textos separados del código y los números y fechas formateados según el idioma. Se entrega solo en español. Activar inglés con un selector de idioma queda como baja prioridad, si queda tiempo.
- **Descartado:** un selector con todos los idiomas de la API (cobertura despareja, interfaz a medio traducir y consultas extra por Pokémon) y escribir los textos directo en el código (traducir después obligaría a tocar cada pantalla).
- **Origen:** Alejo, cierre del grill de la spec (4/12).

## D11 · Caché local con `hive_ce` ([ADR 0001](adr/0001-hive-ce-para-la-cache-local.md))

- **Contexto:** hay que guardar páginas y detalles con el mismo comportamiento en iOS, Android y web.
- **Decisión:** `hive_ce`, con mapas JSON que llevan `schemaVersion`, `fetchedAt` y `etag`, sin adaptadores generados.
- **Descartado:** `sembast` (trae consultas que no necesitamos), `drift` (en web exige wasm y un worker) y `shared_preferences` (no es para datos estructurados).
- **Origen:** ronda 1 de arquitectura (4/12).

## D12 · `dio` y una política de caché propia

- **Contexto:** los timeouts de D6, el ahorro de datos de D2 y FR-017, y los números de ahorro para el README.
- **Decisión:** `dio`, que trae nativos los timeouts de conexión y de recepción, e interceptores para un log de red con bytes y respuestas 304. La vigencia sale de `Cache-Control: max-age`, que también es legible en web por CORS, con 24 h de respaldo. En mobile se guarda el ETag y se manda `If-None-Match`; en web revalida la caché HTTP del navegador, porque el ETag no es legible. El repositorio no repite un pedido que ya está en curso.
- **Descartado:** `http`, con un solo timeout total y sin interceptores.
- **Origen:** ronda 1 de arquitectura (4/12). Alejo: "dio es el estándar".

## D13 · URLs con `#` en la web ([ADR 0002](adr/0002-urls-con-hash-en-web.md))

- **Contexto:** D3 exige poder recargar sin red. El service worker que genera Flutter solo sirve `index.html` sin red para `/` y para URLs con `#`, así que recargar `/pokemon/25` sin red falla.
- **Decisión:** URLs con hash (`/#/pokemon/25`). Cumplen D3 en todas las pantallas y la build funciona en cualquier servidor estático.
- **Descartado:** rutas limpias con un service worker propio y un servidor que redirija todo a `index.html` (más trabajo y más riesgo), y rutas limpias aceptando que la recarga sin red funcione solo en `/`.
- **Origen:** ronda 1 de arquitectura (4/12).

## D14 · Estado de red: `connectivity_plus` más las fallas de red

- **Contexto:** D2 y D8 necesitan saber cuándo se pierde y cuándo se recupera la red.
- **Decisión:** se considera "sin red" cuando el plugin no ve red o la última consulta falló por red, y se vuelve a "con red" con la siguiente respuesta correcta. Así se cubre el caso de un wifi conectado sin internet. Un `ConnectivityCubit` a nivel app maneja la franja del aviso.
- **Descartado:** `internet_connection_checker_plus` (hace pings periódicos a hosts externos y suma otro dominio a la CSP) y usar solo las fallas (no detecta la reconexión).
- **Origen:** ronda 1 de arquitectura (4/12).

## D15 · Roboto incluida; tipografía propia como pendiente

- **Contexto:** D7 pide fuentes incluidas en la app. Roboto es la fuente por defecto de Material, y probablemente la que el motor web va a buscar si la app no la trae.
- **Decisión:** se incluye Roboto con los pesos que usa la interfaz. Una tipografía y un estilado propios quedan como pendiente opcional al final, definidos con mockups (regla de `CLAUDE.md`).
- **Descartado por ahora:** Inter y Nunito, que además obligarían a redirigir el respaldo de fuentes del motor web.
- **Verificado en el plan (4/12):** el motor web (CanvasKit) descarga Roboto de `fonts.gstatic.com` si el `FontManifest` no trae una familia llamada `Roboto` (`canvaskit/fonts.dart` del SDK 3.35.7). Incluirla evita esa descarga. Los archivos salen del propio SDK (`material_fonts`, Apache 2.0).
- **Origen:** ronda 1 de arquitectura (4/12).

## D16 · Imágenes: caché en disco en mobile y del navegador en web

- **Contexto:** el listado usa el sprite chico y el detalle el artwork oficial, los dos de `raw.githubusercontent.com`, que declara 5 minutos de vigencia.
- **Decisión:** `cached_network_image` en mobile (guarda en disco lo visto y lo muestra sin red) e `Image.network` en web (caché del navegador). En los dos, un reemplazo del mismo tamaño mientras carga y otro si falla. Queda documentado que en web, pasados 5 minutos sin red, una imagen puede mostrar el reemplazo.
- **Descartado:** cachear las imágenes con un service worker propio en web (más trabajo y más riesgo).
- **Origen:** ronda 2 de arquitectura (4/12).
- **Ajuste (Alejo, 4/12, prueba en Android):** en mobile, el reemplazo de carga es transparente y el fundido dura 150 ms. Antes era un cuadrado gris con un fundido de 1 s, que dejaba un velo sobre la imagen. Se descartó un fundido propio con `Image` y `CachedNetworkImageProvider` (opción C): con este ajuste alcanzó.

## D17 · Localización con `gen-l10n`

- **Contexto:** D10 y FR-035 piden que la app esté preparada para traducirse desde el primer día.
- **Decisión:** `flutter_localizations` y `gen-l10n` con archivos ARB (`lib/l10n/app_es.arb`), más `intl` para números y fechas en es-AR. "Hace N horas" se arma a mano con textos del ARB, porque Dart no trae un formateador de tiempo relativo.
- **Descartado:** `slang` y `easy_localization` (más funciones, pero una dependencia más).
- **Origen:** ronda 2 de arquitectura (4/12).

## D18 · Seguridad: CSP, validación, hook de secretos y log solo en debug

- **Contexto:** D5 pide CSP, y `e2e/.env` guarda una clave real del LLM.
- **Decisión:**
  1. **CSP con `<meta>` en `web/index.html`,** que solo deja conectarse con la PokéAPI y con `raw.githubusercontent.com`, y cargar scripts y fuentes de la propia app. Se ajusta hasta que la consola quede sin bloqueos.
  2. **Validación:** el id de la ruta tiene que ser un entero positivo antes de consultar; los ids del listado se extraen con una regex estricta; los datos guardados se validan al leerlos y se descartan si fallan.
  3. **Hook de pre-commit versionado** con `gitleaks`; si no está instalado, avisa sin bloquear.
  4. **El log de red solo en debug.**
- **Orden:** si alguno resulta lento o costoso (lo más probable es la CSP), sigue siendo requisito, pero se hace después de asegurar que el resto funciona, como tarea propia y validada por separado.
- **Descartado:** dejar la seguridad solo documentada en el README.
- **Origen:** ronda 2 de arquitectura (4/12).

## D19 · Harness E2E en tres niveles

- **Contexto:** `PLAN.md` fijó Qwen local, solo web, niveles 1 y 2 seguros y el 3 si hay tiempo a las 13:00.
- **Decisión:**
  - **Runner:** Node 22 con TypeScript y Playwright en `e2e/`.
  - **Nivel 1:** tests unitarios y de widgets.
  - **Nivel 2:** scripts deterministas de Playwright para los 10 casos de uso, contra la build web compilada con `--dart-define=E2E=true`, que activa la semántica.
  - **Nivel 3:** un agente que navega solo dentro de `localhost`, toca y escribe por etiqueta, lee el árbol de accesibilidad, corta la red, cambia el tamaño de ventana y captura pantalla. Tiene 25 pasos y 3 minutos por caso, y su veredicto es `PASS`, `FAIL` o `BLOCKED` (uno no reconocido cuenta como `FAIL`). Deja video y `report.html` en `e2e/out/`. Usa cualquier API compatible con OpenAI configurada por variables de entorno; sin configuración, corre solo el nivel 2.
- **Descartado:** Python con Playwright (Node es lo nativo de Playwright) e `integration_test` en Android, que queda como pendiente porque Playwright cubre los flujos de punta a punta en web.
- **Origen:** ronda 2 de arquitectura (4/12).

## D20 · Quedarse en Flutter 3.35.7

- **Contexto:** con Dart 3.9.2, las últimas versiones de `go_router`, `cached_network_image` y `hive_ce_flutter` no son compatibles (piden Dart 3.10 o más).
- **Decisión:** se mantiene Flutter 3.35.7 y `pub` resuelve las versiones anteriores compatibles. Las versiones exactas quedan en el plan.
- **Descartado:** subir de Flutter el día de la entrega (cambian Xcode, Gradle y el toolchain).
- **Origen:** ronda 2 de arquitectura (4/12).

## D21 · Hooks de Claude Code como baranda del repo

- **Contexto:** el agente trabaja con autonomía sobre un repo que tiene una clave real (`e2e/.env`) y un enunciado que no se publica (`challenge/`).
- **Decisión:** hooks de proyecto en `.claude/settings.json` (versionado). Propuestos por Alejo y ajustados por el agente después de probarlos con 18 casos:
  - No leer ni buscar dentro de `.env` ni de `.env.*` (salvo `.env.example`).
  - No editar esos archivos ni `challenge/`.
  - No correr comandos de Bash que mencionen un `.env`, ni `--no-verify`, `push -f` o `reset --hard`.
  - `dart format` después de editar un `.dart`.
  - `flutter analyze` al cerrar cada turno (bloquea una vez si falla).
- **Ajustes del agente:** sumar Grep y `.env.*`, cerrar el hueco de `git push origin -f`, y dejar de bloquear `.env.example`, `process.env` y `Platform.environment`.
- **Límites conocidos:**
  - Una regex es una baranda, no una barrera de seguridad (`e2e/.e""nv` pasa). La protección real sigue siendo `.gitignore` más el hook de `gitleaks` (D18).
  - La regex lee el comando entero, así que también bloquea un `git commit` cuyo mensaje *menciona* la bandera que saltea los hooks de git. Pasó con el primer commit de los hooks; se resolvió reformulando el mensaje.
- **Origen:** Alejo, después de la ronda 1 del plan (4/12).

## D22 · El repositorio expone streams

- **Contexto:** la política de caché (D2, D12) emite primero lo guardado y después lo remoto.
- **Decisión:** `PokemonRepository` devuelve `Stream<Resource<T>>` (`watchPage` y `watchDetail`, con `forceRefresh`). El Cubit solo traduce eventos a estados y no sabe nada de vigencia. Ver `contracts/repository.md`.
- **Descartado:** futures separados con la orquestación en el Cubit, que meten la política de caché en `presentation`.
- **Origen:** grill del plan, ronda 1 (4/12).

## D23 · Estados sellados

- **Contexto:** `CLAUDE.md` pide evitar `bool isLoading` sueltos que puedan contradecirse.
- **Decisión:** clases selladas de primer nivel (`Loading`, `Loaded`, `Empty`, `Error`, y `NotFound` en el detalle). Dentro de `Loaded` del listado, un enum para "cargar más" (`idle`, `loading` o `failed`) y la antigüedad. Ver `data-model.md`.
- **Descartado:** una sola clase con un enum `status` y `copyWith`.
- **Origen:** grill del plan, ronda 1 (4/12).

## D24 · Tests: la estrategia propuesta más golden tests básicos

- **Contexto:** la constitución (VI) pide tests de Cubits, repositorio y DTOs; el agente propuso además una meta de cobertura y descartaba los golden tests.
- **Decisión:**
  - **Tests:** unitarios de lógica pura; el repositorio en 9 escenarios; `bloc_test` de los 3 Cubits; widget tests del listado, la franja y el esqueleto; nivel 2 de E2E.
  - **Cobertura:** al menos 80 % en `domain` y `data`.
  - **Golden tests básicos (Alejo):** listado sin datos, listado con datos y detalle con datos de prueba.
  - **Todo parametrizable para poder testearlo:** las pantallas separan una vista pura (recibe estado y callbacks) del contenedor con `BlocBuilder`; la imagen, el reloj y los datos se inyectan.
- **Detalles de los goldens (ronda 2):**
  - Se usa `matchesGoldenFile` de `flutter_test`, sin paquetes extra.
  - **Sin cargar la fuente real (Alejo):** se usa la fuente de test por defecto, porque lo que interesa es la distribución y los estados, no la tipografía. De paso, los goldens no cambian entre sistemas operativos.
  - **Pantallas:** listado vacío, con datos, con la franja sin conexión y con error; detalle con datos y "no encontrado". Cada una en dos anchos (390 y 1280 px), en modo claro.
  - Imagen inyectada (muestra el reemplazo) y reloj fijo.
- **Descartado:** no tener golden tests (era la propuesta del agente), y cargar Roboto en los goldens (era la propuesta de la ronda 2).
- **Origen:** grill del plan, rondas 1 y 2 (4/12).

## D25 · Dependencias con `RepositoryProvider` y `BlocProvider`, sin `get_it`

- **Contexto:** Alejo preguntó por `get_it`, por ser el estándar. Costaría poco (unos 15 a 20 minutos), pero la constitución (II) prohíbe los localizadores globales, así que adoptarlo exigía enmendarla.
- **Decisión:** se mantiene la constitución. Un único `lib/app/bootstrap.dart` arma `dio`, Hive, las fuentes de datos y el repositorio, y los provee con `RepositoryProvider`. Cada ruta crea su Cubit con `BlocProvider`, y los tests construyen todo a mano.
- **Descartado:** `get_it` solo en la raíz de composición (habría que enmendar la constitución para ganar poco), `get_it` en cualquier clase (esconde dependencias) e `injectable` (genera código para unos 8 registros).
- **Origen:** grill del plan, ronda 2 (4/12).

## D26 · Tema base, y el grill visual antes de las tareas

- **Contexto:** las tareas de UI necesitan un diseño definido; el estilado propio quedó como pendiente (D15).
- **Decisión:** Material 3 con `ColorScheme.fromSeed` (rojo Pokédex), claro y oscuro según el sistema, y Roboto. **Antes de `/speckit-tasks`** se hace un grill visual corto con mockups HTML en `docs/mockups/`: el listado en los 3 anchos, el detalle vertical y horizontal, y los estados (esqueleto, error, vacío, final de lista y la franja en sus dos versiones).
- **Descartado:** hacer el grill visual recién antes de las tareas de UI (las tareas quedarían menos definidas).
- **Origen:** grill del plan, ronda 2 (4/12).

## D27 · Base visual (grill visual, ronda 1)

- **Contexto:** mockups HTML de `docs/mockups/` (V1 a V5), armados por agentes Haiku y revisados en el navegador por el agente principal.
- **Decisión:**
  - **V1:** en el teléfono, cada Pokémon va en una tarjeta elevada. En tablet y escritorio, la grilla de tarjetas.
  - **V2:** el detalle lleva una cabecera teñida con la imagen, el número, el nombre y los tipos; abajo, las secciones. Desde 840 px y en horizontal, la imagen va al costado. El color de la cabecera queda abierto (ver más abajo).
  - **V3:** las barras de estadísticas son de un solo color, con el valor al lado.
  - **V4:** mientras llega la página siguiente se ve una barra lineal fina pegada al borde inferior de la pantalla. Los textos de los demás estados quedan como en el mockup.
  - **V5:** la franja va en gris neutro cuando no hay conexión, y en un tono suave con el botón "Actualizar" cuando vuelve.
- **Descartado:** filas planas en el teléfono, que eran la recomendación del agente; secciones en tarjetas en el detalle; barras coloreadas por valor; indicador circular al pie de la lista; y colores de error en la franja.
- **Abierto:**
  - Alejo ve los diseños poco "Pokémon", porque la franquicia usa colores saturados.
  - Quiere probar un color de acento sacado de la propia imagen de cada Pokémon (dominante o promedio), con transparencia o como borde.
  - Dos agentes Haiku investigan sistemas de diseño basados en Pokémon. Con eso sale una ronda 2 con mockups nuevos.
  - Datos verificados: Flutter 3.35.7 trae `ColorScheme.fromImageProvider`; el artwork admite CORS; y la variante por defecto de Material 3 (`tonalSpot`) desatura, mientras que `fidelity` y `vibrant` conservan la saturación.
- **Origen:** grill visual, ronda 1 (4/12).

## D28 · Identidad "Pokémon": color de cada Pokémon y de los tipos (grill visual, ronda 2)

- **Contexto:** dos agentes Haiku investigaron la estética de las interfaces oficiales y de la comunidad. Coincidieron en colores de tipo saturados, chips en píldora, superficies neutras y texto elegido por contraste. El listado no trae los tipos, así que pintar por tipo en el listado costaría una consulta por ítem (constitución V).
- **Decisión:**
  - **V6:** esquema `fidelity` con semilla roja (#E21C25, aproximado y de una fuente de terceros): la barra superior en rojo con texto blanco y las superficies neutras (grafito en modo oscuro).
  - **V7:** la cabecera del detalle usa el color predominante sacado de la imagen del Pokémon. Si la extracción falla o da un color muy claro u oscuro, usa el color del tipo principal. El texto va blanco u oscuro según el contraste.
  - **V8.1:** los tipos se muestran como píldoras de su color, con la paleta saturada de los 18 tipos de WikiDex y el texto por contraste. Los colores por tipo pasan del pulido opcional (D1) a la base.
  - **V8.2 (Alejo):** cada tarjeta del listado va teñida con el color predominante de su miniatura, sutil (fondo al 10 %). El sprite va en un círculo blanco con borde rojo, y el número va de fondo, grande y en blanco semitransparente (lo tomado de la opción A). El color sale de la miniatura ya descargada, sin consultas extra, y se calcula una vez por sesión (ver D30). Si no se puede calcular, la tarjeta queda neutra.
  - **V8.3:** las barras de estadísticas usan el color de la cabecera.
  - **Marca:** no se usan la Poké Ball, el logo ni la tipografía de marca. El README aclara que es un proyecto de fans, sin afiliación con The Pokémon Company ni Nintendo.
- **Descartado:** `tonalSpot` (apagado y rosado); el color del tipo en la cabecera (sería un segundo sistema de color al lado del extractor); el rojo del tema para todos; chips con borde; tarjetas neutras; y barras siempre rojas.
- **Resuelto en D30:** cómo se arma el extractor.
- **Origen:** grill visual, ronda 2 (4/12).

## D29 · Implementación con agentes: Haiku implementa, Sonnet revisa, PRs chicos

- **Contexto:** Alejo quiere que cada tarea la implemente un agente Haiku y que un agente Sonnet revise cada PR, con iteraciones chicas.
- **Decisión:**
  - **O1 · PRs en GitHub:** repo privado [aoalejo/draftea-pokedex](https://github.com/aoalejo/draftea-pokedex), que se hace público al entregar. Cada iteración es un PR contra la rama de la feature. Sonnet revisa con `gh pr diff` y deja su revisión como comentario. Se mergea con merge commit, para que el historial muestre las tareas y los PRs.
  - **O2 · Menos de 400 líneas por PR:** se cuentan las líneas agregadas más las borradas de código y tests. No cuenta ningún archivo generado por herramientas: `build_runner` (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`, como los adaptadores que generaría Hive), `gen-l10n` y `ios/Podfile`. Tampoco cuentan `pubspec.lock`, las imágenes de los goldens, los fixtures JSON ni los textos de licencia de terceros (`**/LICENSE*`). Las licencias se sumaron en el PR-01, donde la de Roboto (204 líneas) llevaba el PR a 561; Alejo decidió excluirlas porque no es código para revisar, y la licencia Apache 2.0 pide incluir el texto completo.
    - **Ajuste (Alejo, 4/12, durante la implementación):** las fichas subestimaron los tests, y 4 de los primeros 8 PRs pasaron de 400 (PR-02, PR-14, PR-17 y PR-22). Los límites quedan en dos: 400 es el objetivo del que implementa, y recién a partir de 500 se parte el PR en el límite entre tareas.
  - **O3 · Ciclo de cada PR:**
    - Una tarea es un commit, y un PR junta de 1 a 3 tareas del mismo tema.
    - Haiku trabaja con la ficha de la tarea: caso de uso, definición de éxito, archivos y tamaño.
    - Sonnet revisa contra la definición de éxito y la constitución, y exige `analyze` y los tests en verde.
    - Hay hasta 2 vueltas de cambios; si no converge, lo toma el agente principal.
    - Las tareas que no comparten archivos corren en paralelo, cada una en su worktree.
  - **O5 · Orden:** base, P1, P2, P3, P4, identidad visual, CSP tardía, E2E nivel 2, nivel 3 y entrega.
  - **O5 · Recortes:** el alcance se congela a las 13:00, y desde las 14:00 se trabaja solo en la entrega (mediciones, README y dispositivos), sin recortes. Si falta tiempo, se recorta en este orden: Low Priority; E2E nivel 3; E2E nivel 2 a 5 casos; identidad visual con color por tipo en lugar del extractor; goldens a 2 pantallas. Nunca se recortan los tests de Cubits y repositorio ni el README.
- **Descartado:** ramas locales con revisión en archivos (el evaluador no vería PRs reales).
- **Origen:** ronda de orden y recortes (4/12).

## D30 · Color de cada Pokémon: un helper llamado desde la vista

- **Contexto:** D28 necesita el color predominante de cada Pokémon. El agente propuso dos extremos: una interfaz en `domain` con persistencia en Hive y un Cubit propio, o un `FutureBuilder` sin memoria. Alejo propuso algo más simple: una función helper que recibe la imagen y calcula el color, llamada desde la vista.
- **Decisión:** el enfoque de Alejo, con cuatro cuidados:
  1. **Dos funciones.** `colorPredominante(bytes RGBA)` es pura: arma un histograma que ignora los píxeles transparentes y los casi blancos o casi negros, y se prueba con tests unitarios sin Flutter. Un envoltorio chico saca los bytes de la `ImageProvider` que ya se usa para mostrar la miniatura, sin volver a descargarla.
  2. **Memoria por Pokémon:** un mapa de id a color, provisto desde la raíz de la app (no un singleton estático). Así la tarjeta no parpadea al volver a entrar en pantalla, y el detalle usa el mismo color que la tarjeta. Si se entra por un link directo, el color se calcula desde el mismo sprite.
  3. **Inyectable,** con la función real por defecto. Los goldens usan un color fijo.
  4. **Sin persistencia:** sin miniatura no hay color, así que la tarjeta queda neutra y el detalle usa el color del tipo.
- **Por qué no rompe patrones:** el color es un dato visual derivado de la imagen, no estado de negocio (constitución III), y no toca la red ni el almacenamiento (constitución II).
- **Costo:** el decode ya lo paga la miniatura. Recorrer 96 × 96 píxeles lleva alrededor de 1 ms; es una estimación, y se mide en la tarea. Se calcula a medida que aparece cada tarjeta, no las 30 juntas, porque en web corre en el hilo principal.
- **Descartado:**
  - La interfaz en `domain` con Hive y Cubit (sobredimensionada; propuesta del agente).
  - El `FutureBuilder` sin memoria, porque parpadea y recalcula.
  - `ColorScheme.fromImageProvider`, porque cuantiza a 128 colores y es más pesado de lo necesario.
- **Origen:** ronda de orden y recortes, O4 (4/12).

## D31 · Texto oscuro sobre los colores de tipo: negro puro

- **Contexto:** FR-039 exige contraste AA (4,5). Con `#1A1A1A` como texto oscuro, Fuego (#E62829) da 3,90 y Agua (#2980EF) queda justo en el límite.
- **Decisión:** `onColorFor` elige entre blanco y negro puro (`#000000`), el que dé más contraste. Así los 18 tipos cumplen AA, y Alejo lo valida porque "va bien con el rojo fuerte de la marca".
- **Descartado:** mantener `#1A1A1A`, porque Fuego no llega a AA; tocar la paleta de WikiDex, porque se pierde la fidelidad con los colores conocidos.
- **Origen:** revisión del PR-22 (4/12). El agente lo había indicado en el pedido a Haiku antes de consultarlo; Alejo lo validó después.

## D32 · Píxeles grises en el color predominante: se aceptan como están

- **Contexto:** en la revisión del PR-22, Sonnet detectó que los píxeles sin saturación caen en la cubeta de tono 0, la de los rojos. En un Pokémon gris con detalles rojos, el tinte puede salir rojo apagado en vez de gris.
- **Decisión:** se deja así. Con el tinte al 10 % de D30 se nota poco, y no justifica una tarea el día de la entrega. Va a "Pendientes" del README.
- **Descartado:** poner los píxeles con saturación < 0,15 en una cubeta aparte (recomendación del agente); descartarlos, porque un gris con detalles rojos quedaría rojo.
- **Origen:** revisión del PR-22 (4/12).

## D33 · Alejo revisa solo los PRs críticos

- **Contexto:** con 4 PRs en paralelo, la revisión de Alejo pasó a ser el cuello de botella, y la entrega es hoy a las 15:59.
- **Decisión (Alejo, 4/12):** Alejo revisa solo los PRs con funciones críticas, de arquitectura o de conexión. El resto se mergea con la aprobación de Sonnet; el agente principal verifica el comentario y corre `analyze` y los tests en la rama integrada después de cada merge.
  - **Críticos:**
    - PR-02b: contrato del repositorio y errores tipados.
    - PR-05: fuente remota.
    - PR-06: repositorio y Cubit del listado.
    - PR-08: dependencias y router.
    - PR-10: datos del detalle.
    - PR-14, PR-15 y PR-16: caché local, algoritmo de caché y ETag.
    - PR-17: monitor de conexión.
    - PR-25: CSP, porque limita a qué hosts se conecta la app.
    - Propuestos por el agente, a confirmar: PR-28, el agente E2E que maneja la clave del LLM, y PR-30, el README.
  - **Solo Sonnet:** PR-07, PR-09, PR-11, PR-12, PR-13, PR-18 a PR-21, PR-23, PR-24, PR-26, PR-27 y PR-29.
- **Descartado:** que Alejo revise todos los PRs (no entra en el tiempo) o ninguno (la arquitectura es suya, ver la regla de CLAUDE.md).
- **Origen:** pedido de Alejo después de mergear la segunda tanda (4/12).
- **Ajuste (Alejo, 4/12, después de la tercera tanda):** Alejo deja de revisar PRs. Todos se mergean con la aprobación de Sonnet, y el agente principal solo le escala los hallazgos que piden una decisión suya; mientras espera, avanza con lo que no dependa de ella.

## D34 · Señal del plugin de red: gana la última

- **Contexto:** el monitor de conexión (PR-17) junta lo que dice `connectivity_plus` y el resultado de las consultas. Si el plugin dice "hay red" (por ejemplo, wifi sin internet), el estado pasa de "sin conexión" a "conexión restablecida" sin que haya respondido ninguna consulta. En web el plugin es optimista, así que pasa más.
- **Decisión:** se deja así, como dice data-model. Si la persona toca "Actualizar" y falla, vuelve a "sin conexión". Además, al iniciar se lee el estado del plugin (FR-015), y cualquier respuesta HTTP, aunque sea 404 o 500, cuenta como red arriba.
- **Descartado:** hacer una consulta de prueba ante la señal del plugin (más código y otra tarea).
- **Origen:** revisión del PR-17 (4/12).

## D35 · Caché que no abre o falla: la app sigue sin caché

- **Contexto:** ninguna ficha abría las cajas de Hive, y la fuente local solo atrapaba JSON inválidos. Un IndexedDB bloqueado o una caja cerrada podían romper la app.
- **Decisión:**
  - El bootstrap abre las cajas. Si falla, usa una fuente local deshabilitada que no guarda nada; la app funciona online y, sin red, muestra el error con reintentar.
  - La fuente local absorbe los errores del almacenamiento: leer devuelve "no hay nada", y escribir o borrar no hace nada. Expone `delete` para que el loader borre lo que no parsea.
- **Descartado:** mostrar un error al arrancar; que los errores los absorba el loader (la fuente es la frontera con el almacenamiento, y local-storage.md ya dice que nunca rompe la app).
- **Origen:** revisión del PR-14 (4/12).

## D36 · `Resource` queda como está

- **Contexto:** la revisión del PR-02b preguntó si `ResourceFailure.cached` debería llevar la antigüedad, y si `Failure` debería guardar datos para depurar.
- **Decisión:** `cached` sigue siendo `T?`. El repositorio emite primero `ResourceData(cache, fetchedAt)` y recién después la falla, así que el Cubit ya conoce la antigüedad, e ignora el dato repetido. `Failure` queda sin datos de depuración, como pendiente.
- **Descartado:** `ResourceData<T>? cached` (duplica información); un `debugMessage` ahora (no lo necesita nada todavía).
- **Origen:** revisión del PR-02b (4/12).

## D37 · Número de fondo de la tarjeta en tema claro: gris oscuro suave

- **Contexto:** el número grande de fondo iba en blanco al 50 %, como pidió Alejo para la tarjeta (D28). Con el tinte del color de cada Pokémon (D30), en tema claro casi no se ve.
- **Decisión:** en tema claro, negro al 10 %, que se ve como un gris oscuro suave (el complementario del blanco, como en el mockup V8). En tema oscuro sigue en blanco al 50 %.
- **Descartado:** dejarlo en blanco (no se lee en claro); usar el color del Pokémon oscurecido (otro cálculo por tarjeta).
- **Origen:** prueba del PR-23 en el navegador (4/12).

## D38 · LLM del nivel 3 de E2E: modelo local compatible con OpenAI

- **Contexto:** el runner del agente (T058) necesita un LLM compatible con OpenAI. Alejo tiene uno corriendo en su red.
- **Decisión:**
  - El runner usa el modelo local de Alejo.
  - Se configura con `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL`, que el runner lee **solo de las variables de entorno del proceso**. El runner no carga ningún archivo: Alejo exporta las variables en su shell antes de correrlo. Ni la dirección ni la clave se commitean.
  - El razonamiento se elige por pedido con `LLM_THINKING`:
    - `off` manda `chat_template_kwargs: {enable_thinking: false}`;
    - `low`, `high` o `xhigh` mandan `reasoning_effort`.
  - Corre hasta 4 casos en paralelo (`LLM_MAX_PARALLEL=4`).
  - Para cuidar el contexto, en cada paso manda solo el árbol de accesibilidad actual y un resumen corto de los pasos anteriores.
- **Descartado:** un proveedor en la nube, por el costo y porque la clave saldría de la máquina.
- **Origen:** Alejo pasó la configuración del endpoint (4/12).

## D39 · Inglés con selector (T066)

- **Contexto:** baja prioridad (D10). La app está preparada con `gen-l10n` y solo tiene español.
- **Decisión (Alejo, grill de la ronda 3, V9):**
  - **Selector:** ícono de globo en la barra, con un menú "Español / English" (V9 A).
  - **Idioma inicial:** el del sistema si es español o inglés; si no, español.
  - **Persistencia:** la elección se guarda en una caja chica de Hive, `settings_v1`. Si no abre, el idioma vale solo para esa sesión, como en D35.
  - **Qué se traduce:** los textos de la app, los tipos y las estadísticas, con números y fechas según el idioma ("1.7 m" o "1,7 m").
  - **Qué no se traduce:** los nombres de los Pokémon y de las habilidades (D5). La PokéAPI tiene nombres por idioma en `/pokemon-species`, `/ability`, `/type` y `/stat`, pero usarlos suma una consulta por ítem o por habilidad. Además, los nombres oficiales de los Pokémon son iguales en español y en inglés; solo cambian las habilidades. Traducir las habilidades queda como pendiente.
- **Descartado:** el botón segmentado "ES | EN" (no escala a más idiomas); seguir solo el idioma del sistema (la persona no puede elegir).

## D40 · Animaciones: Hero, barras e indicador de tipos (T067)

- **Contexto:** baja prioridad (D1). Hasta ahora, la única animación eran los skeletons que pulsan.
- **Decisión (Alejo, grill de la ronda 3, V10):**
  - **Hero del listado al detalle:** el sprite de la tarjeta viaja y crece hasta el artwork de la cabecera.
  - **Barras de estadísticas:** se llenan al entrar, en 600 ms con ease-out y escalonadas.
  - **Indicador de "cargando más":** tres píldoras de tipo que rebotan en secuencia, con **3 tipos al azar distintos cada vez** que aparece (V10 C). Reemplaza la barra fina al pie del listado. Los skeletons y el spinner del gesto de refresco quedan como están.
  - **Movimiento reducido:** todo lo respeta y, en ese caso, no anima.
- **Descartado:** el anillo de 18 colores (V10 B); no animar (V10 C de la pregunta 1).

## D41 · Tipografía: Rubik en títulos y números (T068)

- **Contexto:** D15 dejaba la tipografía propia como pendiente. La app usa Roboto embebida (D7, D20).
- **Decisión (Alejo, grill de la ronda 3, V11 B):**
  - **Dónde va Rubik:** en títulos y números (nombre y número del Pokémon en la tarjeta y en la cabecera, título de la barra, valores de las estadísticas). Roboto sigue en el resto.
  - **Cómo se embebe:** el TTF variable de Rubik (licencia OFL) sale de `google/fonts`, sin descargas al iniciar. Los pesos se fijan con `FontVariation('wght', …)`.
  - **Impacto:** unos 350 KB más en la descarga web.
  - **CSP y offline:** no cambian, porque la fuente se sirve desde el mismo origen.
- **Descartado:** quedarse con Roboto (Alejo eligió darle más carácter); Nunito en todo (cambia también la lectura de los textos).
- **Origen:** grill de la ronda 3 (4/12).

## D42 · Borde del círculo de la tarjeta, del color del número de fondo

- **Contexto:** el círculo blanco con la miniatura tenía borde rojo (`primary`), y el número grande de fondo va en blanco al 50 % en oscuro y en negro al 10 % en claro (D37).
- **Decisión (Alejo, prueba en su Android):** el borde usa el mismo color que el número de fondo, calculado en un solo lugar.
- **Descartado:** mantener el borde rojo (compite con el tinte de cada Pokémon).
- **Origen:** prueba en dispositivo (4/12).

## D43 · Cabecera del detalle de tamaño fijo

- **Contexto:** al pasar de la vista previa (el sprite chico) al artwork del detalle, la cabecera cambiaba de tamaño y el contenido saltaba.
- **Decisión (Alejo, prueba en su Android):** la cabecera reserva desde el primer momento el lugar del artwork (200 px). La vista previa muestra el sprite centrado en ese lugar, y el artwork lo reemplaza sin mover nada. Se hace con el Hero de T067, que aterriza en ese mismo lugar.
- **Origen:** prueba en dispositivo (4/12).

## D44 · Tarjeta del listado horizontal

- **Contexto:** en el teléfono la tarjeta ocupa todo el ancho (358 × 150) y el contenido quedaba amontonado en el centro. Alejo propuso un boceto: el lado izquierdo redondo, con el círculo del sprite adentro, y el número con el nombre abajo, a la derecha.
- **Decisión (Alejo, grill de la ronda 4, V12 A):**
  - **Forma:** el borde izquierdo es un semicírculo del alto de la tarjeta, y el derecho mantiene las esquinas de 12 px. El círculo blanco del sprite queda concéntrico con ese semicírculo.
  - **Texto:** a la derecha, alineados a la derecha, el número grande y tenue de D37 y el nombre debajo (Rubik 700, 18 px, color de texto normal), que se corta con puntos suspensivos si no entra.
  - **Alto:** 120 px a escala de texto 1, en lugar de 150.
  - **Grilla:** la misma tarjeta en todos los anchos. Para que el número no pise el círculo, las columnas se cuentan con un ancho mínimo de tarjeta de 300 px, en vez del máximo de 200 de D6. Ejemplos: 1 columna por debajo de 600 px, 2 a 700 px, 3 a 1024 px y 3 a partir de 1200 px.
- **Descartado:** 150 px de alto (V12 B), porque se ve pesada. Horizontal solo en el teléfono (V12 C), porque deja dos diseños para mantener.
- **Ajuste del agente (validado por Alejo):** el mockup decía "hasta 340 px". Con un máximo, a 768 px salían 3 columnas de unos 237 px y el número no entraba. Por eso la cuenta usa un mínimo de 300 px.
- **Origen:** propuesta de Alejo y mockup `docs/mockups/v12-tarjeta-horizontal.html` (4/12).

## D45 · Nivel 3 del E2E: resultados y próximos pasos

- **Contexto:** el runner del nivel 3 (D19, D38) se corrió por primera vez el 4/12 contra un modelo local (Qwen 35B, 3B activos). Se hicieron cuatro corridas, con arreglos al harness entre una y otra (#60, #61, #62). Mejor resultado por caso: 6 de 10 en PASS. Los 3 BLOCKED explican qué herramienta les faltó, y CU-010 quedó pendiente. Ningún resultado marcó un bug de la app; el nivel 2 cubre los mismos casos y pasa 45 de 45.
- **Decisión (Alejo, grill de cierre):**
  - **Rol:** no es un gate de CI. Es una regresión exploratoria que corre fuera del horario laboral y deja un reporte de "qué salió mal o distinto" respecto de los últimos días. El gate sigue siendo el nivel 2.
  - **Próximos pasos, en orden:**
    1. Una herramienta de scroll. Sin ella no se puede probar el scroll infinito (CU-002), y esta app la necesita.
    2. Visión: pedir un modelo con visión y que el harness le mande las capturas. Los casos visuales (CU-007, 008 y 009) no se pueden verificar con el árbol de accesibilidad.
    3. Una herramienta `network_log`, para CU-009 (pedidos de imágenes) y CU-010 (cero consultas dentro de la vigencia).
    4. Una corrida de comparación con un modelo más capaz. Las fallas parecen del harness más que del modelo, pero la comparación lo confirma.
  - **Casos de uso:** al escribirlos hay que separar lo que se verifica con el árbol de lo visual, y no pedir tiempos que el agente no puede medir.
- **Descartado:** usar el nivel 3 como gate de CI, porque no es determinístico. También declarar lo visual como exclusivo del nivel 2: Alejo prefiere darle visión al agente.
- **Origen:** grill de cierre del nivel 3 (4/12).

## D46 · Correcciones posteriores a la entrega: refresco y caché del navegador

- **Contexto:** una revisión posterior a la entrega encontró dos fallas, y las dos se confirmaron antes de decidir.
  - **Salto en la lista:** al refrescar estando al final del listado, `onItemVisible` pide la página siguiente durante el refresco. Ese pedido sobrevive cuando la página 1 nueva rearma la lista, así que queda #1–30 seguido de #61–90. Un test lo reproduce (`Expected: <31> Actual: <61>`).
  - **"Refrescar" en web no salía a la red:** la PokéAPI responde `max-age=86400`. En Chrome, la página 1 refrescada llegó con `fromDiskCache=true`. El E2E no lo veía porque los tests que tocan la red usan `route`, y eso apaga la caché del navegador.
- **Decisión (Alejo, grill post-entrega):**
  - **Caché del navegador:** todo refresco forzado manda `Cache-Control: no-cache`. La PokéAPI lo acepta por CORS, con un preflight que el navegador guarda 24 h. En mobile no cambia nada, porque `dio` no tiene caché HTTP.
  - **Qué es "consultar al servicio" al refrescar:** saltear las cachés del lado de la app, incluida la del navegador. La respuesta del CDN de la API cuenta como del servicio (glosario, FR-030).
  - **Entrega:** un PR contra `main` que queda abierto, implementado por Haiku y revisado por Sonnet. `main` queda como se entregó.
  - **Salto en la lista:** dos cambios.
    - Una guarda: `onItemVisible` y `retryLoadMore` no hacen nada mientras se refresca.
    - Al rearmar la lista con la página 1 de la red, se cancelan los pedidos en curso de las demás páginas. Es la misma regla que tendría un número de generación ("nada de antes del rearmado sobrevive"), pero con el mecanismo que el Cubit ya usa: una suscripción cancelada no vuelve a llamar.
  - **Tests:**
    - el del Cubit que reproduce el salto;
    - uno de la fuente remota con el adaptador falso de `dio`, que verifica el header con y sin refresco forzado;
    - un E2E de nivel 2 en Chrome que verifica, con el protocolo de DevTools y sin `route`, que "Refrescar" no llega desde la caché del navegador.
- **Descartado:**
  - Un parámetro anti-caché, porque esquiva también el CDN: cada refresco le pegaría al servidor de origen.
  - Un cliente HTTP basado en `fetch`, porque suma una dependencia.
  - Corregir solo los docs, porque FR-030 seguiría sin cumplirse en web.
  - Un número de generación por pedido, porque tendría que subir justo al rearmar la lista y suma un segundo mecanismo de invalidación. Se puede revisar si aparece otro camino que reciba datos sin pasar por `_request`.
- **Origen:** revisión externa y grill post-entrega (4/12).
