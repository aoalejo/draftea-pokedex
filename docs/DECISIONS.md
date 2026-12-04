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
- **A verificar en el plan:** que la web no pida nada a `fonts.gstatic.com` al iniciar.
- **Origen:** ronda 1 de arquitectura (4/12).

## D16 · Imágenes: caché en disco en mobile y del navegador en web

- **Contexto:** el listado usa el sprite chico y el detalle el artwork oficial, los dos de `raw.githubusercontent.com`, que declara 5 minutos de vigencia.
- **Decisión:** `cached_network_image` en mobile (guarda en disco lo visto y lo muestra sin red) e `Image.network` en web (caché del navegador). En los dos, un reemplazo del mismo tamaño mientras carga y otro si falla. Queda documentado que en web, pasados 5 minutos sin red, una imagen puede mostrar el reemplazo.
- **Descartado:** cachear las imágenes con un service worker propio en web (más trabajo y más riesgo).
- **Origen:** ronda 2 de arquitectura (4/12).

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
