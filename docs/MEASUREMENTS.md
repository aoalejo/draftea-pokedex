# Mediciones de los criterios de éxito

Respaldo numérico de SC-001 a SC-009 (T060, D4). La parte **web** se midió con un script. La de **dispositivos reales** (SC-004 en mobile y SC-009) se midió en un Xiaomi Redmi Note 13 Pro+ y un iPhone 11; está más abajo.

## Cómo se midió (web)

- **Comando:** `tool/build_web.sh --dart-define=E2E=true` y después, en `e2e/`, `npm run measure`. El script es `e2e/measure/measure.spec.ts` y corre en el proyecto `measure` de Playwright. No entra en `npm test`. Imprime la tabla y deja los números en `e2e/measure/results.json` (ignorado por git).
- **Entorno:** MacBook con Apple M5 (macOS 26.4), Chrome headless de Playwright 1.65 (Chromium), Node 22. Build release servida desde `localhost:8080`.
- **Red:** real. Los pedidos van a `pokeapi.co` y `raw.githubusercontent.com`, sin límites de ancho de banda. Los tiempos dependen de esa conexión.
- **Ojo:** son números de una máquina de escritorio rápida. Sirven como piso. El criterio de dispositivos (SC-004 en mobile, SC-009) se mide aparte.
- **Fecha de la corrida:** 4/12/2026.

## Resultados web

| Criterio | Objetivo | Resultado medido | Pasa |
|---|---|---|---|
| SC-001 | Primera página completa (nombres, números e imágenes) en menos de 2 s, con la app iniciada | **580 ms** (mediana de 5). Desde la navegación, con el arranque de Flutter incluido: **1277 ms** (mediana de 5) | Sí |
| SC-002 | Menos de 50 KB por página y una sola consulta de datos | **1 consulta** de 1,2 KB, más los 30 sprites (25,4 KB): **26,7 KB** de cuerpo (31,9 KB con cabeceras HTTP), en una ventana de 390 px | Sí |
| SC-003 | Reabrir lo ya visto, dentro de la vigencia, sin consultas | **0** consultas a `pokeapi.co` al recargar el listado y **0** al recargar el detalle de Pikachu | Sí |
| SC-004 (web) | Sin red, con datos vistos, listado y detalle en menos de 1 s, recargando | Listado **540 ms** y detalle #25 **530 ms** (mediana de 5; incluyen arrancar Flutter) | Sí |
| SC-004 (Android) | Igual, en el Redmi Note 13 Pro+ (build release, apertura en frío) | Listado **898 ms** y detalle #25 **680 ms** (mediana de 5; ver abajo) | Sí |
| SC-004 (iOS) | Igual, en el iPhone 11 (build profile, apertura en frío) | Listado **450 ms** (mediana de 8) y detalle **367 ms** (mediana de 7, abriéndolo desde el listado; ver abajo) | Sí |
| SC-005 | Catálogo completo: 1025 especies, #001 a #1025, sin repetidos ni faltantes | **1025** únicos, 0 faltantes, 0 fuera de rango, 0 repetidos a la vista; 48 desplazamientos, 6 s | Sí |
| SC-006 | Ancho de 320 a 1920 px, vertical y horizontal, sin contenido cortado | 8 anchos x 2 orientaciones x (listado y detalle) = **32** casos, sin overflow (ver abajo) | Sí |
| SC-007 | Links directos válidos abren el Pokémon correcto; atrás vuelve donde corresponde | **20/20** ids al azar (semilla fija) en pestaña nueva; atrás vuelve al listado en **5/5** | Sí |
| SC-008 | Cada fallo da un mensaje y una salida, nunca pantalla en blanco | **7/7** casos (ver abajo) | Sí |
| SC-009 (Android) | 60 fps en el Redmi Note 13 Pro+ | Build profile: **458 de 460** cuadros dentro de 16,7 ms; los 2 lentos son los primeros 0,22 s de la grabación, ninguno durante el scroll (ver abajo) | Sí |
| SC-009 (iOS) | 60 fps en el iPhone 11 | Build profile: **328 de 329** cuadros dentro de 16,7 ms; el lento es de los primeros 0,13 s de la grabación (ver abajo) | Sí |

### Notas por criterio

**SC-001.** "Con la app iniciada" se mide así: se abre `/#/pokemon/99999` (que no pide el listado), se espera la pantalla de "no encontrado" y se cuenta desde el toque en "Ir al listado" hasta que Bulbasaur está en pantalla **y** terminaron de bajar los sprites de todas las tarjetas visibles. Cada corrida usa un contexto nuevo (IndexedDB vacío), así que los datos salen de la red. El número "desde la navegación" repite eso desde `goto('/')`.

**SC-002.** Se mide en una ventana de teléfono (390 x 844), donde entra una sola página. En escritorio (1280 x 720) la grilla muestra más de 30 tarjetas y la app pide la segunda página, así que ahí hay 2 consultas. Eso es el comportamiento esperado del scroll infinito, no un exceso. Los bytes de cuerpo salen de `request.sizes()`. Los sprites que la ventana no pidió se bajan aparte para sumar siempre los 30. El umbral de 50 KB se cumple con margen en cuerpo y también contando cabeceras.

**SC-003.** Se cuentan los pedidos del contexto a `pokeapi.co` después de ver el listado y el detalle, recargando cada uno. Dentro de las 24 h de vigencia no sale ninguno.

**SC-004 (web).** Se visitan el listado y `/#/pokemon/25`, se espera al service worker, se pone el contexto sin red y se abre cada pantalla en una pestaña nueva (recarga completa). Se mide hasta ver Bulbasaur y hasta ver la altura (0,4 m) del detalle.

**SC-005.** Se recorre la lista con la rueda, juntando los números de las tarjetas visibles hasta llegar a 1025. Se verifica el conjunto exacto 1..1025 y que ninguna vista tenga números repetidos.

**SC-006.** `test/layout/overflow_sweep_test.dart` monta el listado con 30 Pokémon y el detalle de Pikachu en 320, 360, 390, 600, 840, 1024, 1280 y 1920 px. Vertical es ancho x 2 de alto y horizontal es ancho x 0,5. Verifica que `tester.takeException()` sea nulo. Usa la fuente de prueba de `flutter_test`, que es más ancha que Roboto, así que el barrido es conservador. **Encontró un overflow real** en el detalle horizontal de 320 a 390 px: la fila de las estadísticas tenía 174 px fijos (etiqueta de 130 más valor de 44) en una columna de 128 px. Se corrigió en `stat_bars.dart` (etiqueta y valor se encogen en columnas angostas) en este mismo PR.

**SC-007.** Los ids salen de un generador con semilla fija (`20261204`), así que la corrida se repite. Se verifica el `#NNN` y el nombre en pantalla (comparado sin signos, para casos como `mr-mime`). Para atrás: listado, link directo en la misma pestaña, `goBack()`. Nota: un link directo abierto en pestaña nueva no tiene pantalla anterior dentro de la app (el detalle no muestra flecha de volver), así que ahí "atrás" es el del navegador.

**SC-008.** Casos probados, todos con mensaje y botón de salida:

| Caso | Mensaje | Salida |
|---|---|---|
| Sin red y sin datos, listado | "No hay conexión" | Reintentar |
| Sin red y sin datos, detalle | "No hay conexión" | Reintentar |
| Servicio caído (`page.route` con HTTP 500), listado | "Algo salió mal" | Reintentar |
| Servicio caído (HTTP 500), detalle | "Algo salió mal" | Reintentar |
| Pokémon inexistente (`/#/pokemon/99999`) | "Pokémon no encontrado" | Ir al listado |
| Caché dañada (valores de IndexedDB reemplazados por JSON roto) y sin red, listado y detalle | "No hay conexión" | Reintentar |
| Caché dañada y con red | La entrada se descarta y el listado carga normalmente | n/a |

La caché se corrompe desde `page.evaluate`, reescribiendo cada valor de las cajas `pokedex_pages_v1` y `pokedex_details_v1`, con la app cerrada.

## Helper de color (T050, T048)

- **Resultado:** mediana de **~0,75 ms** por cálculo de color. Es el dato que informó el agente principal con el log de T050 (`PokemonColorCache` registra `color #id: N µs` en debug); este PR no lo volvió a medir.
- **Dónde se midió:** en la VM de Dart (`flutter test`), no en un teléfono ni en el navegador. En un dispositivo real, y sobre todo en el Redmi, puede ser mayor. Se vuelve a mirar en los dispositivos con el log en modo debug o con la línea de tiempo de DevTools.
- Se calcula una sola vez por Pokémon y por sesión (D30), así que no se repite al volver a mostrar la tarjeta.

## Dispositivos reales

### SC-004 en mobile

Redmi medido por adb e iPhone 11 medido con una grabación de pantalla de Alejo (abajo).

1. Con la app instalada y con red, abrir el listado y el detalle de Pikachu (#25) para que queden guardados.
2. Modo avión.
3. Cerrar la app del todo y volver a abrirla. Cronometrar (grabación de pantalla, cuadro a cuadro) desde el toque en el ícono hasta ver el listado, y después hasta ver el detalle de #25.
4. Repetir 5 veces y anotar la mediana. Objetivo: menos de 1 s.

| Dispositivo | Listado (mediana de 5) | Detalle #25 (mediana de 5) | Pasa |
|---|---|---|---|
| Xiaomi Redmi Note 13 Pro+ | 898 ms (831 a 1028) | 680 ms (616 a 814) | Sí |
| iPhone 11 | 450 ms (433 a 583) | 367 ms (350 a 467), #001 desde el listado | Sí |

**Cómo se midió en el iPhone 11** (4/12, 13:10, build profile instalada desde la terminal de Alejo):
- **Sin red:** modo avión y wifi apagado. Datos guardados de antes.
- **Grabación de pantalla de iOS** con 9 aperturas: cerrar la app desde el selector, tocar el ícono y después abrir el detalle de Bulbasaur (#001) desde el listado.
- **Lectura del video:** un script con `ffmpeg` mira cada cuadro: el brillo medio, la franja roja de la barra de la app y el cambio con el cuadro anterior.
  - **Apertura:** desde el primer cuadro que se mueve después de la pantalla de inicio quieta (empieza la animación del ícono) hasta que el listado queda quieto.
  - **Detalle:** desde el primer cuadro de la transición hasta que el detalle queda quieto.
- **Corridas descartadas:**
  - Una apertura no era en frío: la app volvió desde el selector, sin la pantalla de arranque blanca.
  - En un detalle, antes de tocar hubo scroll del listado.
- **Ojo con el número:**
  - iOS no graba los toques, así que el detalle se mide desde que empieza la transición. Mide sobre todo esa animación: el contenido guardado ya está en el primer cuadro.
  - Es una build profile, no release. El arranque del motor es igual de rápido o un poco más lento que en release.
  - El detalle es el de #001, no el de #25 como en el Redmi.

**Cómo se midió en el Redmi** (4/12, 12:17, build release con la tarjeta horizontal):
- **Sin red:** modo avión y wifi apagado. adb sigue funcionando por USB.
- **Datos guardados:** el listado ya visto y el detalle de #25 abierto con red unos minutos antes.
- **Cada corrida:** `am force-stop`, pantalla de inicio, `screenrecord` y `am start` de la actividad. El detalle se abre directo en `/pokemon/25`, con el extra `route` de Flutter, igual que la recarga de `/#/pokemon/25` en web.
- **Lectura del video:** un script con `ffmpeg` compara cada cuadro con el anterior. El tiempo va desde el primer cuadro que cambia (empieza la ventana de la app) hasta el primero desde el cual la pantalla ya no cambia: el listado con sprites y el aviso "Sin conexión, datos descargados hace…", o el detalle con altura y peso.
- **Qué hay en el medio:** la mayor parte del tiempo es pantalla negra mientras arranca el motor de Flutter. Después aparece el contenido guardado.
- **Ojo con el número:**
  - Mide desde la reacción de la pantalla, no desde el toque del dedo, así que le faltan unas decenas de milisegundos.
  - En el detalle, las barras de estadísticas siguen animándose cuando el contenido ya está a la vista. Esa animación no cuenta.
  - La corrida más lenta del listado fue de 1028 ms. La mediana cumple el objetivo.

### SC-009 (60 fps)

Redmi y iPhone 11 medidos en build profile (abajo).

1. `fvm flutter run --profile -d <dispositivo>` (nunca en debug).
2. DevTools › Performance.
3. Con la red activa y la caché vacía (desinstalar y reinstalar), hacer scroll del listado de forma continua mientras cargan páginas e imágenes.
4. Anotar los fps promedio y los cuadros lentos (los que tardan más de 16,7 ms) de la UI y del raster, de una sesión de al menos 30 s.

| Dispositivo | fps | Cuadros lentos (UI / raster) | Pasa |
|---|---|---|---|
| Xiaomi Redmi Note 13 Pro+ | 60 (todos los cuadros del scroll dentro del presupuesto) | 0 / 2, ambos al empezar la grabación | Sí |
| iPhone 11 | 60 (todos los cuadros del scroll dentro del presupuesto) | 0 / 1, al empezar la grabación | Sí |

**Medición en el iPhone 11, build profile** (4/12, 13:07).

- Export de DevTools de Alejo, con `isProfileBuild: true`, iOS 26.5, Flutter 3.35.7. Pantalla a 60 Hz.
- Scroll del listado con red: 329 cuadros en 2 tandas (200 y 129 cuadros seguidos).
- **UI (build):** mediana de 0,8 ms; p90 de 2,1 ms; p99 de 7,7 ms; máximo de 14,6 ms. Ningún cuadro pasa el presupuesto.
- **Raster:** mediana de 2,1 ms; p90 de 3,6 ms; p99 de 6,5 ms. Un solo cuadro lo pasa (77,1 ms), a los 0,13 s de empezar la grabación; ninguno durante el scroll.
- La sesión es más corta que los 30 s del procedimiento (7,6 s con cuadros), pero cubre dos tandas de scroll con carga de imágenes.

**Medición en el Redmi Note 13 Pro+, build profile** (4/12, 11:47). Es la que vale para SC-009.

Datos:
- Export de DevTools de Alejo, con `isProfileBuild: true`, Flutter 3.35.7, motor Impeller.
- Pantalla a 60 Hz según DevTools (presupuesto de 16,7 ms por cuadro).
- App instalada de cero (caché vacía), scroll del listado con red mientras cargaban páginas e imágenes.
- 460 cuadros en 5 tandas de scroll, la más larga de 263 cuadros (unos 4,4 s seguidos). Flutter solo dibuja cuadros cuando algo se mueve, así que los 271 s de grabación incluyen pausas sin cuadros.

Resultado:
- **UI (build):** mediana de 0,9 ms; p90 de 1,8 ms; p99 de 3,3 ms; máximo de 13,1 ms. Ningún cuadro pasa el presupuesto.
- **Raster:** mediana de 2,2 ms; p90 de 3,6 ms; p99 de 7,2 ms. Dos cuadros lo pasan: el primero de la grabación (136,5 ms) y otro a los 0,22 s (28,3 ms). Ninguno durante el scroll.
- **Cuadros que pasan el presupuesto:** 2 de 460 (0,4 %).
- Frente a la build debug, el build bajó de 1,4 a 0,9 ms de mediana y el p99 de 14,2 a 3,3 ms.

**Medición preliminar en el Redmi Note 13 Pro+, en build debug** (4/12, 10:54). Queda como referencia.

Datos:
- Export de DevTools de Alejo.
- 608 cuadros, pantalla a 60 Hz (presupuesto de 16,7 ms por cuadro).
- Scroll del listado con red.

Resultado (debug es más lento que profile; esto es un piso):
- **UI (build):** mediana de 1,4 ms; p90 de 5,1 ms; p99 de 14,2 ms; máximo de 29,8 ms.
- **Raster:** mediana de 2,3 ms; p90 de 4,9 ms; p99 de 7,0 ms; máximo de 8,7 ms.
- **Cuadros que pasan el presupuesto:** 6 de 608 (1,0 %). Todos por build, ninguno por raster. Es compatible con que en profile se sostengan los 60 fps, pero el número que vale es el de la build profile.
