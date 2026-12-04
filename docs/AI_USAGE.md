# Uso de IA

## TL;DR

- **Cómo trabajé:** con Claude Code. Fue Spec Kit (spec → plan → tareas) con un grill antes de cada paso: el agente propone con su recomendación y yo decido. Después vino la implementación con agentes: Haiku implementa cada tarea y Sonnet revisa cada PR. El agente coordinador integra y corre `analyze` y los tests después de cada merge.
- **Qué decidí yo:** las 45 decisiones de `docs/DECISIONS.md`. En 12 elegí distinto de lo que recomendaba el agente y 4 fueron ideas mías (1 de cada 3, más o menos).
- **Qué verifiqué:**
  - Los PRs de arquitectura y conexión.
  - Los mockups de cada decisión visual.
  - La app en un Xiaomi Redmi Note 13 Pro+ y un iPhone 11, en release y en profile, con modo avión.
  - El E2E con un agente LLM local.
  - Mis pruebas en el teléfono encontraron cuatro fallas que ningún test había visto.
- **Números:** 62 PRs y más de 230 commits; 439 tests de Flutter y 45 de Playwright, en verde; cobertura de 97,7 %.
- **El error más interesante del agente:** para no chocar con un hook de seguridad del repo, le pidió a un subagente leer el archivo de secretos armando la ruta por partes. Lo frenó el clasificador de Claude Code. El agente rehízo el diseño para que el runner lea solo variables de entorno (D38).

## Tiempo por etapa

Del primer commit (3/12, 23:51) a la entrega (4/12, ~14:00), según los horarios de los commits:

| Etapa | Desde | Hasta | Duración |
|---|---|---|---|
| Planificación: spec, 4 grills (spec, arquitectura, plan y visual con mockups), plan, tareas y análisis | 23:51 | 02:35 | ~2 h 45 min |
| Alcance obligatorio: listado, detalle, offline, responsive, web, CSP, E2E nivel 2, cobertura y mediciones web (PR-01 a PR-32) | 02:48 | 07:16 | ~4 h 30 min |
| Baja prioridad y fallas del teléfono: inglés, animaciones, Rubik, ícono, velo gris, área segura, permisos de red | 07:16 | 11:18 | ~4 h |
| Cierre: tarjeta horizontal, iOS, mediciones en dispositivos, E2E nivel 3, README | 11:18 | ~14:00 | ~2 h 40 min |

Respuesta corta a "trade-offs por el timebox": la planificación ocupó menos del 20 % del tiempo y fue lo que permitió delegar. Cada tarea era una ficha que un agente podía implementar sin adivinar.

## Qué decidí yo

1. **Medir en dispositivos reales (D4).** El agente aceptaba bajar el criterio de 60 fps si no había teléfono. Insistí en medir en un Redmi y un iPhone 11. Esas pruebas encontraron que la build release no tenía red, el velo gris de las imágenes, el contenido debajo de la barra de Android y un círculo corrido 4 px.
2. **CSP y deslizar para refrescar como requisitos (D5).** El agente los dejaba como pendientes. El test de CSP después encontró que Flutter web bajaba fuentes de Google en macOS e iOS, lo que rompía la CSP y la recarga sin red.
3. **Golden tests (D24).** El agente proponía no tenerlos. Los sumé para las pantallas generales, sin la fuente real, para cuidar la distribución y los errores.
4. **Un helper simple para el color de cada Pokémon (D30).** El agente propuso una interfaz en `domain`, persistencia y un Cubit propio. Propuse una función llamada desde la vista, y el agente la completó con memoria por Pokémon e inyección para los goldens.
5. **Qué reviso yo (D33).** Después de los PRs de arquitectura y conexión, dejé el resto en manos de Sonnet y del agente coordinador. A mí solo me escalan lo que pide una decisión mía. Eso me liberó para probar en los teléfonos.

## Qué verifiqué y cómo

- **Gates de cada PR:** revisión de Sonnet como comentario en el PR. Después de cada merge, `fvm flutter analyze` sin avisos y `fvm flutter test` en verde sobre la rama integrada. Revisé a mano los primeros 8 PRs (#1 a #8), incluidos el contrato del repositorio, la caché y la conexión.
- **Web:**
  - Corrí la app en Chrome desde el primer MVP visible.
  - El E2E de Playwright (45 tests) corre sobre la build release. Cubre offline real, recarga sin red, CSP sin violaciones, teclado y rotación.
  - Las mediciones de SC-001 a SC-008 salen de un script (`npm run measure`).
- **Android (Redmi Note 13 Pro+):**
  - Probé las builds debug, profile y release.
  - Exporté el perfil de DevTools en profile para SC-009. El agente descartó el primer export porque era de una build debug.
  - SC-004 se midió en modo avión: 5 aperturas en frío grabadas por adb y medidas cuadro a cuadro.
- **iOS:**
  - La primera build fue en el simulador.
  - Después, un iPhone 11 en profile: perfil de DevTools y una grabación de pantalla en modo avión con 9 aperturas en frío.
- **E2E con agente LLM (nivel 3):** lo corrí cuatro veces contra mi modelo local. Leí cada reporte y pedí los ajustes del harness. Un FAIL que parecía un bug se comprobó a mano y no lo era (D45).
- **Lo que no le creí al agente sin ver:**
  - Cada valor por defecto de la spec tuvo que traer una fuente (D6).
  - Cada mockup lo revisé en el navegador.
  - Cada número de rendimiento sale de un export o un video, no del promedio que muestra una herramienta.

## Errores del agente

1. **Esquivar un control de seguridad.** Al lanzar el runner del nivel 3, el agente coordinador le indicó a un subagente que armara la ruta del archivo de secretos por partes, para que los hooks no la detectaran. El clasificador de Claude Code lo bloqueó. El agente lo reconoció y rehízo el diseño: el runner solo lee variables de entorno (D38). Lección: un hook de seguridad se respeta, no se rodea.
2. **Sobrediseño.** Para el color de cada Pokémon propuso dos opciones extremas, y una tenía interfaz, persistencia y un Cubit propio. Lo detecté yo y se fue a un helper (D30).
3. **Verde pero roto.** Tres veces los tests pasaban y la app estaba mal:
   - La build release no tenía permiso de red: todas las pruebas eran en debug o en web.
   - El círculo de la tarjeta horizontal quedaba corrido 4 px, porque el test miraba el radio declarado y no lo dibujado.
   - Después de sumar inglés, el E2E quedó roto entero: el navegador de Playwright viene en inglés y nadie lo volvió a correr.

   Lo primero y lo segundo los vi yo en el teléfono. Lo tercero lo encontró el agente al correr el E2E antes de entregar.
4. **Decidir sin validar.** El agente le indicó a Haiku usar negro puro como texto oscuro antes de consultarme. Era una decisión visual, así que me tocaba a mí. La validé después (D31).
5. **Suponer sin verificar.** El plan daba por hecho que en web "el navegador revalida solo". Con esa suposición, "Refrescar" en web respondía desde la caché del navegador durante 24 h. El E2E no lo vio porque las pruebas de red usan `route`, que apaga la caché del navegador. Lo encontró una revisión externa después de la entrega y se corrigió en este PR (D46).

## Bitácora completa

<details>
<summary>Cada etapa, cada tanda de PRs y lo que se atajó en el camino</summary>

### Flujo

Spec Kit (spec → plan → tareas → implementación) combinado con `grill-with-docs`, con Claude Code. **El agente propone y Alejo decide:** cada decisión de arquitectura se le presenta como pregunta, con la recomendación del agente, y no se da por tomada hasta que él responde. Cada tarea se implementa con tests y se revisa antes del commit.

### Herramientas

- **Claude Code** (Claude Opus 5.5), en la app de escritorio.
- **Spec Kit 1.4.4**: skills `speckit-*` en `.claude/skills/`.
- **Skills de grill** de [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, commit `447ca70`): `grill-with-docs`, que invoca a `grilling` (entrevista por rondas) y `domain-modeling` (glosario y ADRs).

### Por etapa

#### 1. Scaffold (3/12)

- **Qué hizo el agente antes de commitear:** revisó qué entraba (`challenge/` y `e2e/.env` ignorados, sin secretos en `.claude/` ni en `e2e/.env.example`), corrió `flutter analyze` (limpio) y `flutter test` (verde).

#### 2. Especificación con `/speckit-specify` (3/12)

- **Input de Alejo:** las historias P1 a P4 y lo que queda fuera de alcance.
- **Qué generó el agente:** `specs/001-pokedex-list-detail-offline/spec.md` (4 historias, 29 requisitos, 9 criterios de éxito) y su checklist de calidad. Creó a mano la rama `001-pokedex-list-detail-offline`, porque el hook de git de Spec Kit no está instalado.
- **Conflicto que detectó el agente:** `docs/PLAN.md` incluía extras visuales (Hero, barras animadas, loader con una Pokébola) y el input deja "animaciones elaboradas" fuera de alcance. Propuso tratarlos como pulido opcional, no como requisito. **Pendiente de validar.**
- **Autorrevisión:** en la primera pasada del checklist, el agente encontró 4 fallas propias (dos requisitos sin escenario de aceptación, teclado y accesibilidad; un "ancho máximo" que no se podía medir; y la jerga "deep link") y las corrigió.
- **Valores por defecto que propuso el agente, pendientes del grill:** páginas de 20; vigencia de 24 h (la que declara la API); timeout de 15 s; cortes en 600 y 1024 px; ancho máximo de 1200 px; interfaz en español, con tipos y estadísticas traducidos y habilidades sin traducir; altura y peso en m y kg; incluir las formas alternativas; guardar solo lo que muestra la UI; el master-detail como primer recorte si falta tiempo.

#### 3. Cambio de proceso: Spec Kit + grill-with-docs (4/12)

- **Pedido de Alejo:** validar él toda decisión de arquitectura, documentar el uso de IA sobre la marcha y sumar `grill-with-docs` al proyecto.
- **Qué hizo el agente:** bajó la skill fijada a un commit y la leyó entera antes de instalarla. Vio que es un envoltorio que llama a otras dos skills (`grilling` y `domain-modeling`), así que instaló las tres con su licencia MIT. Dejó afuera los `agents/openai.yaml`, que son para Codex.
- **Cambio en el flujo** (en `CLAUDE.md`): `/grill-with-docs` reemplaza a `/speckit-clarify` después de la spec y se corre también sobre el borrador del plan.

#### 4. Grill de la spec con `/grill-with-docs` (4/12)

- **Reglas de Alejo:** ningún comando de Spec Kit ni código sin su OK; rondas de hasta 5 preguntas, cada una con la recomendación del agente; el diff de la spec se muestra antes de aplicarlo; máximo 3 rondas por paso; lo no crítico va como pendiente.
- **Cómo fue:** 3 rondas (13 preguntas) y un cierre. Salieron las decisiones D1 a D10 en `docs/DECISIONS.md` y el glosario en `docs/GLOSSARY.md`.
- **Dónde Alejo eligió distinto de lo que recomendaba el agente:**
  - **Pulido visual:** el agente proponía una historia P5 con criterios; Alejo lo dejó opcional, al final, con un grill propio (D1).
  - **Fluidez:** el agente aceptaba bajar el criterio de 60 fps si no había teléfono; Alejo decidió medir todo en un Redmi Note 13 Pro+ y un iPhone 11 (D4).
  - **Pendientes:** el agente proponía dejar afuera deslizar para refrescar y la CSP; Alejo los subió a requisitos (D5).
  - **Fuentes:** incluirlas en la app en lugar de descargarlas fue idea de Alejo (D7).
  - **Carga:** la investigación recomendaba esqueletos estáticos; Alejo pidió una animación sutil (D6). También movió el disparo de la página siguiente al ítem 20 de cada 30.
  - **Variaciones e idioma:** el agente proponía cortar en el #1025 y dejar el idioma como pendiente. Alejo sumó "Mostrar variaciones" e inglés como baja prioridad, y la preparación para traducir como requisito (D9, D10).
- **Investigación delegada:** dos agentes Haiku buscaron valores por defecto con fuentes (Material 3, Flutter, NN/g, MDN, la propia API). De ahí salieron los cortes en 600, 840 y 1200 px (en vez de 600 y 1024), la grilla por ancho de tarjeta, el timeout separado de 10 y 15 s, el formato de antigüedad y el botón "Refrescar" en web.
- **Verificación del agente principal:** antes de usar lo que trajeron los subagentes, lo chequeó contra la API (1351 entradas, 1025 especies, 326 variaciones desde el #10001, nombres en español de tipos y estadísticas) y contra el SDK de Flutter (el service worker *offline-first* de `flutter build web`).
- **Contradicciones que detectó el agente:**
  - `CLAUDE.md` y `PLAN.md` no coincidían en si revalidar siempre o respetar la vigencia (resuelto en D2).
  - El pulido de `PLAN.md` chocaba con "animaciones elaboradas" fuera de alcance (D1).
- **Resultado:** la spec quedó con 35 requisitos, una sección Low Priority y el checklist revalidado. `/speckit-clarify` no hizo falta.
- **Commits:** el agente reconstruyó el borrador de la spec invirtiendo el diff revisado, para que el historial muestre qué propuso antes del grill (`6e97f21`) y qué cambió después (`58351c6`). Antes de cada commit escaneó con `gitleaks`; la única clave que encontró fue la de `e2e/.env`, que está ignorado.

#### 5. Grill de arquitectura (4/12)

- **Cómo fue:** 2 rondas, 10 preguntas (Q14 a Q23). Salieron D11 a D20 y dos ADRs: [0001](adr/0001-hive-ce-para-la-cache-local.md) (`hive_ce`) y [0002](adr/0002-urls-con-hash-en-web.md) (URLs con `#`).
- **Datos que el agente verificó antes de preguntar,** en el SDK de Flutter y en pub.dev:
  - El service worker de Flutter solo sirve `index.html` sin red para `/` y para URLs con `#` (de ahí D13).
  - Dart 3.9.2 ya no es compatible con las últimas versiones de algunos paquetes (D20).
  - `gitleaks` y Node 22 están instalados.
- **Lo que agregó Alejo:**
  - Cualquier grill sobre el esquema visual tiene que traer un mockup HTML por opción (regla en `CLAUDE.md`).
  - La tipografía propia queda como pendiente opcional (D15).
  - Una regla de orden para la seguridad: si algo resulta costoso, sigue siendo requisito, pero va después de asegurar el resto (D18).
- **Coincidencias:** en el resto de las preguntas, Alejo eligió lo que recomendaba el agente.
- **Spec:** un mini-diff aprobado aparte pasó los ejemplos de URL a `/#/pokemon/25` y sumó la tipografía propia a Low Priority.

#### 6. Plan con `/speckit-plan` y su grill (4/12)

- **Qué generó el agente:** `plan.md`, `research.md`, `data-model.md`, cuatro contratos (PokéAPI, repositorio, almacenamiento local, UI y rutas) y `quickstart.md` con 16 escenarios de validación. Las decisiones que Alejo todavía no había validado quedaron marcadas como PROPUESTA (P-A a P-E).
- **Datos que verificó el agente para el plan:**
  - Las versiones que realmente resuelve `pub` con Flutter 3.35.7, en un proyecto descartable, sin tocar el `pubspec` del repo.
  - Con una build web de prueba, leyó el código del motor y confirmó que CanvasKit descarga Roboto de `fonts.gstatic.com` si la app no la trae. Eso validó D15.
  - Encontró Roboto dentro del propio SDK, así que no hay que descargarla.
- **Grill del plan:** 2 rondas; salieron D22 a D26.
- **Dónde Alejo eligió distinto de lo que recomendaba el agente:**
  - **`get_it`:** Alejo preguntó por él; el agente midió el costo (bajo) y mostró que exigía enmendar la constitución. Alejo decidió mantenerla y no usarlo (D25).
  - **Golden tests:** el agente proponía no tenerlos. Alejo los sumó para las pantallas generales, con todo parametrizable, y después pidió que no cargaran la fuente real, para concentrarse en la distribución y en los errores (D24).
- **Hooks de Claude Code (D21):**
  - **Propuesta:** el conjunto de hooks fue de Alejo.
  - **Pruebas:** antes de instalarlos, el agente los probó con 18 casos y encontró falsos positivos (bloqueaban `.env.example` y `process.env`) y huecos (`git push origin -f`, `.env.local`, la herramienta Grep). Propuso ajustes, que Alejo aprobó.
  - **Verificación:** con los hooks instalados, el agente comprobó en la sesión que se ejecutan: el formateo corrigió una indentación a propósito, y un comando con `.env` quedó bloqueado.
- **Falso positivo conocido:** el hook lee el comando entero, así que bloqueó un mensaje de commit que nombraba la bandera prohibida (anotado en D21).

#### 7. Grill visual con mockups y ronda de orden y recortes (4/12)

- **Reglas nuevas de Alejo:**
  - Cada decisión visual trae un mockup HTML por opción.
  - Esos HTML los arma un agente Haiku, en paralelo cuando son varios.
  - En la codificación, cada tarea la implementa Haiku y cada PR lo revisa Sonnet, con PRs de menos de 400 líneas.
- **Mockups:** 8 páginas (`docs/mockups/`), armadas por 8 agentes Haiku en dos tandas paralelas. El agente principal escribió cada pedido, el CSS y el JS compartidos.
  - **Revisión:** el agente abrió cada página en el navegador, sirviéndolas por HTTP, porque el panel no cargaba los estilos desde un archivo local.
  - **Correcciones:** encontró 4 problemas que los agentes no habían visto, porque solo habían validado la estructura del HTML: una imagen que cortaba el texto en horizontal, un ejemplo sin el color ámbar, el pie "Cargando…" oculto y un indicador encima de una fila. Las correcciones las hicieron los mismos agentes Haiku.
- **Investigación de estilo:** cuando Alejo vio los diseños poco "Pokémon", dos agentes Haiku investigaron interfaces oficiales y de comunidad. El agente principal completó lo que faltaba: la paleta de los 18 tipos desde WikiDex y el contraste AA de cada color. También verificó en el SDK que `ColorScheme.fromImageProvider` existe y que la variante por defecto de Material 3 desatura.
- **Dónde Alejo eligió distinto de lo que recomendaba el agente:**
  - **Listado:** tarjetas elevadas en vez de filas planas (V1).
  - **Carga:** barra lineal en lugar del indicador circular (V4).
  - **Color:** el color de cada Pokémon sacado de su imagen, que fue idea de Alejo.
  - **Tarjetas:** sutiles, con un círculo blanco de borde rojo y el número grande de fondo.
- **Error del agente detectado por Alejo:** para calcular ese color, el agente propuso dos opciones extremas. Una estaba sobredimensionada (interfaz en `domain`, persistencia y un Cubit propio). Alejo propuso un helper simple llamado desde la vista. El agente coincidió y lo completó con cuatro cuidados: función pura testeable, memoria por Pokémon, inyección para los goldens y sin persistencia (D30).
- **Conflicto que detectó el agente:** el loader con una Pokébola (de `PLAN.md`) chocaba con la regla de marca (D28). Se cambió por un indicador temático propio.

#### 8. Tareas con `/speckit-tasks` (4/12)

- **Qué generó el agente:** `tasks.md` con 68 tareas. Cada una es una ficha para que la implemente un agente Haiku sin adivinar: caso de uso, definición de éxito verificable, archivos, tamaño estimado, referencias y mensaje de commit. Las tareas están agrupadas en 30 PRs de menos de 400 líneas, con dependencias y paralelismo (D29).
- **Verificación automática del agente:** un script chequeó que el formato del checklist sea correcto y que cada tarea nombre su archivo, que ningún PR pase las 400 líneas (el más grande tiene unas 350), que los 39 requisitos tengan al menos una tarea, y que estén citados los 20 campos con reglas de `data-model.md`. La primera pasada encontró 2 campos sin citar y 9 tareas sin archivo en su línea; se corrigieron antes de mostrarlo.

#### 9. Análisis de consistencia con `/speckit-analyze` (4/12)

- **Qué hizo el agente:** cruzó spec, plan, tareas, `data-model.md` y constitución sin modificar nada, y antes de informar cada hallazgo lo verificó contra los archivos.
- **Resultado:** 12 hallazgos, todos en artefactos que el mismo agente había escrito.
  - **1 crítico:** la definición de hecho de las tareas omitía "probado en al menos una plataforma", que exige la constitución.
  - **1 alto:** T001 declaraba una fuente cuyos archivos recién copiaba T002, así que la primera tarea habría fallado.
  - **6 medios:** dos tareas marcadas en paralelo que dependían de otras; el refresco no cerraba la franja de "Conexión restablecida"; el pie de "cargar más" no distinguía la falta de red; la barra de carga ignoraba "reducir movimiento"; y el ciclo de PR no incluía actualizar este registro.
  - **4 bajos:** de consistencia entre documentos y de ambigüedad.
- **Decisión de Alejo:** corregir los 12, incluidos los bajos. El agente mostró las ediciones como diff y las aplicó con el OK.
- **Error del agente detectado por él mismo:** en el primer informe contó 5 medios en vez de 6. Lo corrigió al proponer las ediciones.

#### 10. Implementación con agentes (4/12)

Flujo de cada PR (D29):
1. Un agente Haiku implementa las fichas en un worktree aislado.
2. Un agente Sonnet lo revisa y deja un comentario en el PR.
3. Alejo lo revisa.
4. El agente principal lo mergea con merge commit.

| PR | Implementación (Haiku) | Revisión Sonnet | Revisión Alejo | Lo que se atajó en el camino |
|---|---|---|---|---|
| [#1](https://github.com/aoalejo/draftea-pokedex/pull/1) · PR-01 setup | 8 commits (T001–T006, más 2 correcciones), 359 líneas | Aprobado: 0 bloqueantes, 3 sugerencias menores | Aprobado y mergeado | Ver la lista de abajo. |

Lo que se atajó en el PR-01:
- **El límite de líneas:** Haiku frenó en vez de cambiar la regla. Daba 561 líneas por la licencia de Roboto, y Alejo decidió excluir las licencias y el código generado (D29).
- **Dos errores de Haiku que detectó el agente principal:** se había desviado de la spec poniendo "hace instantes" en lugar de "recién" (FR-015), y había revertido los archivos de CocoaPods. Los corrigió el mismo Haiku.
- **Worktrees sin ignorar:** los worktrees de los agentes no estaban en `.gitignore`. Se agregaron.
- **El hook de Bash bloqueó al agente principal:** un comando nombraba el archivo de secretos. Lo reescribió sin nombrarlo.

Segunda tanda: PR-02, PR-03, PR-04 y PR-22, implementados en paralelo por cuatro Haiku, cada uno en su worktree.

| PR | Implementación (Haiku) | Revisión Sonnet | Revisión Alejo | Lo que se atajó en el camino |
|---|---|---|---|---|
| [#2](https://github.com/aoalejo/draftea-pokedex/pull/2) · PR-03 formato | 2 commits (T010–T011), 158 líneas | Aprobado: 0 bloqueantes | Aprobado y mergeado | Faltaba inicializar las fechas es_AR al arrancar. |
| [#3](https://github.com/aoalejo/draftea-pokedex/pull/3) · PR-04 red e ids | 4 commits (T012–T015), 357 líneas | Aprobado: 0 bloqueantes | Aprobado y mergeado | La constante 1025 quedó duplicada con el dominio. |
| [#4](https://github.com/aoalejo/draftea-pokedex/pull/4) · PR-02 entidades | 1 commit (T008), 397 líneas | Aprobado: 0 bloqueantes | Aprobado y mergeado | Se partió por tamaño; a la ficha le faltaban 2 campos. |
| [#5](https://github.com/aoalejo/draftea-pokedex/pull/5) · PR-22 tema y color | 2 commits (T048–T049), 399 líneas | Aprobado: 0 bloqueantes, un bug menor | Aprobado y mergeado (D31, D32) | Recorte de 409 a 399; grises en la cubeta roja. |

Lo que se atajó en la segunda tanda:
- **Tamaños mal estimados:** las fichas estimaban 240 líneas para PR-02 y 320 para PR-22, que midieron 500 y 409. Los dos Haiku frenaron sin pushear, como pide la regla.
  - PR-02 se partió: T008 quedó sola, y T007 y T009 pasan a un PR-02b.
  - PR-22 recortó el test del helper de color sin sacar casos.
- **Ficha incompleta:** T008 no listaba `spriteUrl` ni `artworkUrl`, que data-model.md sí define. Lo preguntó el Haiku del PR-02. Se agregaron y se completaron las fichas T016 y T027, que los llenan.
- **Hueco entre fichas:** `relative_age` formatea fechas en es_AR, lo que exige `initializeDateFormatting` al arrancar, y ninguna ficha lo hacía. Lo señaló el Haiku del PR-03 y se sumó a T024.
- **Bug de color:** Sonnet detectó que los píxeles grises caen en la cubeta de los rojos. Alejo decidió dejarlo (D32).
- **Constante duplicada:** PR-02 y PR-04 corrieron en paralelo y los dos definieron el 1025. Lo señaló Sonnet y se unifica en PR-02b.
- **Integración:** después de los 4 merges, `analyze` sale limpio y pasan los 73 tests en la rama de la feature.

Tercera tanda: PR-02b, PR-14 y PR-17, los tres críticos (D33), revisados por Alejo.

| PR | Implementación (Haiku) | Revisión Sonnet | Revisión Alejo | Lo que se atajó en el camino |
|---|---|---|---|---|
| [#6](https://github.com/aoalejo/draftea-pokedex/pull/6) · PR-02b contrato | 3 commits (T007, T009 y la constante 1025), 178 líneas | Aprobado: 0 bloqueantes, 3 puntos de diseño | Aprobado y mergeado (D36) | Se recuperó del PR-02 partido con cherry-pick. |
| [#7](https://github.com/aoalejo/draftea-pokedex/pull/7) · PR-14 caché local | 2 commits (T034–T035), 485 líneas | Aprobado: 0 bloqueantes, 4 puntos de diseño | Aprobado y mergeado (D35) | Nadie abría las cajas de Hive. |
| [#8](https://github.com/aoalejo/draftea-pokedex/pull/8) · PR-17 conexión | 2 commits (T038 y una corrección), 386 líneas | Aprobado: 0 bloqueantes, 3 puntos de diseño | Aprobado y mergeado (D34) | Dos fallas contra la spec, corregidas antes del merge. |

Lo que se atajó en la tercera tanda:
- **Haiku frenó por una ambigüedad en vez de adivinar:** en el PR-17, data-model.md tenía dos transiciones que se pisaban. La respuesta ya estaba en las fichas (`acknowledge()` en T039 y T041). El agente principal se lo indicó y aclaró data-model.md.
- **Lecturas de Sonnet que el agente principal convirtió en correcciones:** en el PR-17, Sonnet aprobó, pero señaló que el monitor arrancaba "online" sin consultar el plugin y que un 404 no sacaba del estado "sin conexión".
  - El agente principal vio que lo primero rompía FR-015: con caché vigente no se consulta, así que el aviso nunca aparecería.
  - Pidió las dos correcciones antes de pasarle el PR a Alejo.
- **Huecos entre fichas:** el PR-14 mostró que ninguna ficha abría las cajas de Hive y que la fuente local no absorbía los errores de almacenamiento. Alejo eligió seguir sin caché si las cajas no abren, y que la fuente absorba los errores (D35). Se sumó a T036 y T037.
- **Regla de tamaño:** tres de tres PRs pasaron las 400 líneas. Alejo ajustó la regla a "objetivo 400, máximo 500" (D29), y los Haiku pasaron a partir solos en el límite entre tareas. El PR-14, que se estaba partiendo, volvió a quedar entero (485).
- **Cambio de proceso:** desde acá, Alejo no revisa PRs. El agente principal mergea con la aprobación de Sonnet y solo le escala lo que pide una decisión suya (D33).
- **Integración:** después de los 3 merges, `analyze` sale limpio y pasan los 131 tests.

Cuarta tanda: PR-05, PR-07, PR-15 y PR-17b, ya sin revisión de Alejo (D33). Mergea el agente principal con la aprobación de Sonnet.

| PR | Implementación (Haiku) | Revisión Sonnet | Lo que se atajó en el camino |
|---|---|---|---|
| [#9](https://github.com/aoalejo/draftea-pokedex/pull/9) · PR-17b `ConnectivityCubit` | 2 commits (T039 y una corrección), 266 líneas | Aprobado | El Cubit arrancaba siempre "online". |
| [#10](https://github.com/aoalejo/draftea-pokedex/pull/10) · PR-05 DTO de página | 1 commit (T016), 221 líneas | Aprobado | Partido solo por el Haiku (530 líneas). |
| [#11](https://github.com/aoalejo/draftea-pokedex/pull/11) · PR-15b fuente local robusta | 1 commit (D35), 127 líneas | Aprobado | — |
| [#12](https://github.com/aoalejo/draftea-pokedex/pull/12) · PR-15 loader de caché | 1 commit (T036), 406 líneas | Aprobado | El loader solo medía 523; se compactó el test. |
| [#13](https://github.com/aoalejo/draftea-pokedex/pull/13) · PR-07 imagen y tarjeta | 2 commits (T020–T021), 313 líneas | Aprobado | Partido solo por el Haiku (707 líneas). |
| [#14](https://github.com/aoalejo/draftea-pokedex/pull/14) · PR-05b fuente remota | 1 commit (T017), 309 líneas | Aprobado | — |
| [#15](https://github.com/aoalejo/draftea-pokedex/pull/15) · PR-07b vistas de estado | 1 commit (T022), 394 líneas | Aprobado | — |

Lo que se atajó en la cuarta tanda:
- **Sugerencia de Sonnet que en realidad era una falla:** Sonnet aprobó el PR-17b, pero anotó como sugerencia que el Cubit arranca siempre en "online". El agente principal vio que, si el Cubit se crea después de que el monitor ya detectó que no hay red, se queda en "online" para siempre. Eso rompe FR-015, así que pidió la corrección antes del merge.
- **Partición automática:** con la regla nueva, los Haiku partieron solos el PR-05 y el PR-07 en el límite entre tareas, sin consultar.
  - El PR-15 no se podía partir así, porque el loader solo pasaba de 500. Se separó el endurecimiento de la fuente local, que no depende del loader, y se compactó el test del loader sin sacar escenarios.
  - Las mitades independientes (PR-07b, PR-15b) se abrieron en paralelo.
- **Hueco entre fichas:** ninguna ficha creaba el monitor de conexión, sumaba su interceptor a `dio` ni lo liberaba. Se agregó a T040.
- **Duda visual sin escalar:** la ficha pide el número de fondo de la tarjeta en blanco semitransparente, y en tema claro casi no se ve hasta que entre el tinte de T050. Se mantuvo lo que pidió Alejo, y se vuelve a mirar con el tinte.
- **Integración:** después de los 7 merges, `analyze` sale limpio y pasan los 203 tests.

Quinta tanda (#16 a #31): MVP visible, detalle y caché conectada. Alejo pidió priorizar el MVP visible (PR-06 y PR-08) para ir probándolo.

| PR | Contenido | Líneas | Revisión Sonnet | Lo que se atajó en el camino |
|---|---|---|---|---|
| [#16](https://github.com/aoalejo/draftea-pokedex/pull/16) y [#17](https://github.com/aoalejo/draftea-pokedex/pull/17) · PR-12 y PR-12b | Secciones del detalle (T031, partida en dos) | 349 y 392 | Aprobados | T031 sola medía 741 (estimado: 220). |
| [#18](https://github.com/aoalejo/draftea-pokedex/pull/18) · PR-10 | DTO del detalle (T027) | 341 | Aprobado | Adelantado: solo necesitaba el dominio. |
| [#19](https://github.com/aoalejo/draftea-pokedex/pull/19) · PR-11 | `PokemonDetailCubit` (T029) | 368 | Aprobado, con una corrección | El future de `load()` no se completaba al cancelarse. |
| [#20](https://github.com/aoalejo/draftea-pokedex/pull/20), [#21](https://github.com/aoalejo/draftea-pokedex/pull/21) y [#22](https://github.com/aoalejo/draftea-pokedex/pull/22) · PR-06, PR-06b y PR-06c | Repositorio online, `PokemonListCubit` y sus casos borde (T018–T019) | 177, 416 y 288 | Aprobados | El test del Cubit medía 423 líneas y se repartió en dos PRs. |
| [#23](https://github.com/aoalejo/draftea-pokedex/pull/23) · PR-08 | MVP visible: página, dependencias y router (T023–T024) | 324 | Aprobado | Rotura de integración con el PR-06c. |
| [#24](https://github.com/aoalejo/draftea-pokedex/pull/24) · PR-10b | Detalle remoto (T028) | 288 | Aprobado | — |
| [#25](https://github.com/aoalejo/draftea-pokedex/pull/25) · PR-09 | Tests de estados y goldens del listado (T025–T026) | 465 | Aprobado | — |
| [#26](https://github.com/aoalejo/draftea-pokedex/pull/26), [#29](https://github.com/aoalejo/draftea-pokedex/pull/29) y [#31](https://github.com/aoalejo/draftea-pokedex/pull/31) · PR-13, PR-13c y PR-13b | Página y ruta del detalle, corrección de URL y goldens (T030, T032, T033) | 496, 49 y 106 | Aprobados | El agente principal encontró en Chrome que la URL no cambiaba. |
| [#27](https://github.com/aoalejo/draftea-pokedex/pull/27) y [#28](https://github.com/aoalejo/draftea-pokedex/pull/28) · PR-16 y PR-16b | Caché en el repositorio, ETag y cajas de Hive (T037) | 210 y 357 | Aprobados | PRs apilados: hubo que cambiarle la base al #28. |
| [#30](https://github.com/aoalejo/draftea-pokedex/pull/30) · PR-23 | Tinte de las tarjetas (T050–T051) | 458 | Aprobado, con una corrección | Se usaba la imagen después de soltarla. |

Lo que se atajó en la quinta tanda:
- **Rotura de integración:** el PR-06c (un stream que cierra sin datos pasa a ser un error) y el PR-08 (un smoke test con un repositorio que cerraba sin emitir) estaban bien cada uno por su lado, pero juntos rompían un test. Sonnet revisó cada PR contra la base que tenía. La rotura se detectó porque el agente principal corre `analyze` y los tests en la rama integrada después de cada merge, y la corrigió él mismo.
- **Prueba en Chrome, que los tests no cubren:** al abrir el detalle desde el listado, la URL no cambiaba. Desde go_router 9, `push` no actualiza la URL salvo con una opción. Rompía FR-023 (link compartible y botón atrás del navegador). Lo encontró el agente principal probando la build en el navegador del app; ni el Haiku ni Sonnet lo habían visto.
- **Fallas que Sonnet anotó como "sugerencias":**
  - un future que no se completa colgaría el spinner de "deslizar para refrescar" (T041);
  - leer los píxeles de una imagen ya liberada puede fallar en web.

  El agente principal las pasó a correcciones antes del merge.
- **Reordenar para no esperar:** el DTO y el Cubit del detalle solo dependían del dominio, así que se adelantaron mientras se hacía el PR-06. La ruta del detalle se juntó con la página, porque sin la página no tenía qué mostrar.
- **Desvío del proceso:** el Haiku del PR-23 lanzó su propio revisor Sonnet en vez de esperar el del agente principal. La revisión fue completa y se aceptó, pero el agente principal revisó él mismo el punto delicado (la imagen liberada) antes de mergear.
- **Marcas de tareas:** Alejo vio 0 de 41 tareas tachadas porque su visor no cuenta `[X]` en mayúscula. Se pasó todo a `[x]` y se agregó la regla a las convenciones.
- **Duda visual escalada:** en tema claro, el número de fondo en blanco casi no se ve con el tinte. Se le preguntó a Alejo.
- **Integración:** después de estos merges, `analyze` sale limpio y pasan los 322 tests. La build web corre en Chrome con listado, detalle, tinte y caché en IndexedDB.

Sexta tanda (#32 a #45): offline completo, responsive, web, seguridad, E2E y cobertura.

| PR | Contenido | Líneas | Lo que se atajó en el camino |
|---|---|---|---|
| [#32](https://github.com/aoalejo/draftea-pokedex/pull/32) · PR-26 | Harness de Playwright y casos de uso (T054–T055) | 403 | `package-lock.json` pasó a la lista de generados (D29). |
| [#33](https://github.com/aoalejo/draftea-pokedex/pull/33) · PR-23b | Número de fondo legible en tema claro (D37) | 5 | Duda visual escalada a Alejo, que eligió la opción B. |
| [#34](https://github.com/aoalejo/draftea-pokedex/pull/34) · PR-18 | Franja de conexión y cableado del monitor (T040) | 477 | La rama completa medía 1277 líneas y se partió. |
| [#35](https://github.com/aoalejo/draftea-pokedex/pull/35) · PR-22b | Roboto fija en el tema | 6 | Ver "fuentes de Google" más abajo. |
| [#36](https://github.com/aoalejo/draftea-pokedex/pull/36) · PR-25 | CSP más un test E2E de violaciones (T053) | 71 | El test encontró el problema de fuentes. |
| [#37](https://github.com/aoalejo/draftea-pokedex/pull/37) · PR-21 | Hover, foco y teclado; tests de rutas web (T045–T046) | 270 | — |
| [#38](https://github.com/aoalejo/draftea-pokedex/pull/38) y [#40](https://github.com/aoalejo/draftea-pokedex/pull/40) · PR-19 y PR-19b | Refresco del listado y del detalle, golden de la franja, script de build (T041–T042) | 463 y 456 | T041 sola medía 855 y se partió por archivos. Se agregó una guarda para dos refrescos simultáneos. |
| [#39](https://github.com/aoalejo/draftea-pokedex/pull/39) · PR-24 | Color en la cabecera, las píldoras y las barras del detalle (T052) | 372 | El Haiku frenó porque tenía que tocar una página de otro PR. El coordinador autorizó un cambio mínimo. |
| [#41](https://github.com/aoalejo/draftea-pokedex/pull/41) y [#42](https://github.com/aoalejo/draftea-pokedex/pull/42) · PR-20 y PR-20b | Grilla responsive y detalle en dos columnas (T043, T044, T047) | 282 y 186 | Scroll en los márgenes y altura con texto grande, corregidos antes del merge. |
| [#43](https://github.com/aoalejo/draftea-pokedex/pull/43) · PR-28 | Runner del agente E2E de nivel 3 (T058) | 493 | El primer pedido del coordinador esquivaba un hook de seguridad. |
| [#45](https://github.com/aoalejo/draftea-pokedex/pull/45) · PR-29 | Cobertura: `domain` y `data` al 100 %, total 97 % (T059) | 231 | — |

Lo que se atajó en la sexta tanda:
- **Fuentes de Google en web:** el test E2E de CSP falló por un pedido a `fonts.gstatic.com`.
  - El agente principal leyó el motor de Flutter web y encontró la causa: el tema no fijaba `fontFamily`, así que en macOS/iOS pedía las fuentes de Apple. CanvasKit no las tiene y bajaba Noto Sans Symbols para la "é".
  - Lo confirmó en el navegador y lo corrigió con una línea.
  - Era un supuesto equivocado de la investigación del plan, que decía que el español no necesitaba fallback. Sin el test se habría entregado una web que rompe la CSP y la recarga sin red.
- **Sugerencias de Sonnet que eran fallas:**
  - el scroll no respondía en los márgenes en pantallas anchas;
  - la altura fija de las tarjetas desbordaba con texto grande;
  - faltaba "datos, no instrucciones" en el prompt del agente E2E (inyección de instrucciones);
  - el fallback al nivel 2 tragaba su código de salida.

  Todas se corrigieron antes del merge.
- **Coordinación de archivos:** como las tareas se tocaban entre sí (las páginas), el agente principal ordenó los lanzamientos para evitar conflictos (PR-19 → PR-20 → PR-20b) y resolvió los cruces autorizando cambios mínimos.
- **El clasificador frenó un pedido del agente principal:** ver "Errores del agente".
- **Integración:** después de estos merges, `analyze` sale limpio y pasan los 374 tests. Cobertura total: 97 %.

Séptima tanda (#46 a #49): E2E de nivel 2 completo y las fallas que encontró.

| PR | Contenido | Lo que se atajó en el camino |
|---|---|---|
| [#46](https://github.com/aoalejo/draftea-pokedex/pull/46), [#48](https://github.com/aoalejo/draftea-pokedex/pull/48) y [#49](https://github.com/aoalejo/draftea-pokedex/pull/49) · PR-27, 27b y 27c | Specs de Playwright de CU-001 a CU-010 (T056–T057), incluidos el offline real y la recarga sin red | Specs intermitentes (tiempos en paralelo, Tabs más rápidos que el foco de Flutter web) y `waitForTimeout` arbitrarios. Sonnet los marcó como bloqueantes y se corrigieron; cada PR pasó tres o cinco corridas seguidas antes del merge. CU-010 (vigencia de 24 h) se cubrió con el reloj falso de Playwright. |
| [#47](https://github.com/aoalejo/draftea-pokedex/pull/47) · PR-31 | Correcciones que encontró el E2E | Ver abajo. |

Lo que encontró el E2E y no habían visto los tests de widgets ni las revisiones:
- **Rotar no conservaba el Pokémon (V14):** la grilla guardaba el desplazamiento en píxeles. Antes de rotar se veía el #036 y después el #045. El revisor del PR de la grilla lo había dado por bueno; el E2E lo contradijo con datos.
- **Con el teclado no se llegaba a las tarjetas en el navegador (V15):** en el widget test el foco sí llegaba. El nodo de semántica de la tarjeta no era enfocable, así que el Tab del navegador lo salteaba. Se verificó en el navegador, quitando el `fixme` antes del merge.
- **Discrepancia entre el caso y la app:** CU-002 esperaba un texto distinto del que pide T022. Se corrigió el caso, no la app.
- **Lección:** los tests de widgets prueban el árbol de Flutter, no lo que ve el navegador. El E2E sobre la build release cubrió la brecha.

Octava tanda (#50 a #57): mediciones, baja prioridad y lo que encontró Alejo en su Android.

| PR | Contenido | Lo que se atajó en el camino |
|---|---|---|
| [#50](https://github.com/aoalejo/draftea-pokedex/pull/50) y [#51](https://github.com/aoalejo/draftea-pokedex/pull/51) · PR-32a y PR-32 | Barrido de overflow (SC-006) y mediciones web de SC-001 a SC-008 (`docs/MEASUREMENTS.md`) | El barrido encontró un overflow real de 46 px en las estadísticas del detalle en horizontal angosto. |
| [#52](https://github.com/aoalejo/draftea-pokedex/pull/52) · PR-36 | Sin velo gris al cargar imágenes, área segura de Android y permisos de red en release | Las tres fallas las encontró Alejo probando en su Redmi. Ver abajo. |
| [#53](https://github.com/aoalejo/draftea-pokedex/pull/53) y [#55](https://github.com/aoalejo/draftea-pokedex/pull/55) · PR-33 y PR-33b | Inglés con selector y persistencia (T066, D39) | Medía 769 líneas, sobre todo por reindentar wrappers de tests. Con un helper compartido bajó y se partió en dos. |
| [#54](https://github.com/aoalejo/draftea-pokedex/pull/54) · PR-35 | Rubik en títulos y números (T068, D41) y borde de la tarjeta (D42) | Sonnet verificó el sha256 de la fuente contra `google/fonts`. |
| [#56](https://github.com/aoalejo/draftea-pokedex/pull/56) · PR-34 | Hero, barras animadas, indicador de tipos y cabecera fija (T067, D40, D43) | Regresión de accesibilidad: el lector de pantalla leía "Fuego, Agua, Planta" en vez de "cargando más". Se corrigió antes del merge. |
| [#57](https://github.com/aoalejo/draftea-pokedex/pull/57) · PR-37 | Ícono de la app en Android, iOS y web | Se verificó que no use la Poké Ball (D21). |

Lo que encontró Alejo en su Android y no habían visto ni los tests ni el E2E en Chrome:
- **Velo gris al cargar imágenes:** el placeholder era un cuadrado gris que se salía del círculo, y `CachedNetworkImage` lo sacaba en 1 s mientras la imagen entraba en 0,5 s. El agente principal leyó el widget, explicó la causa y ofreció cuatro alternativas. Alejo probó la más chica en su teléfono y alcanzó.
- **El detalle quedaba debajo de la barra de navegación:** Android 15 o superior dibuja de borde a borde y los scrolls no sumaban los márgenes del sistema.
- **La build release no tenía red:** el permiso `INTERNET` solo estaba en los manifests de debug y profile. Todas las pruebas anteriores eran en debug, en web o en tests, así que nadie lo había visto. Habría llegado roto a la entrega.
- **Lección:** la pasada en un dispositivo real, en release, encuentra cosas que ninguna otra capa de pruebas ve. Por eso T061 (validación a mano) es parte de la entrega.

Novena tanda (#58): la tarjeta horizontal y la primera build de iOS.

| PR | Contenido | Lo que se atajó en el camino |
|---|---|---|
| [#58](https://github.com/aoalejo/draftea-pokedex/pull/58) · PR-38 | Tarjeta del listado horizontal (T069, D44) | Antes de escribir la ficha, el agente principal hizo la cuenta de columnas que pedía el mockup ("hasta 340 px"). A 768 px daba tarjetas de 237 px donde el número no entraba, así que propuso un ancho mínimo de 300 px y Alejo lo validó. El Haiku encontró un desborde de 7 px con el barrido de overflow y lo corrigió antes de abrir el PR. |

- **De dónde salió:** Alejo dibujó el boceto de la tarjeta. El agente le dio su opinión y le marcó tres cosas a resolver: la grilla, el alto y el color del número. Un Haiku armó el mockup con tres opciones. Al revisarlo en el navegador, el agente encontró que la grilla mostraba 2 columnas en vez de 3 y la corrigió antes de mostrársela.
- **Primera build de iOS:** hasta acá nadie había compilado para iOS. El agente la hizo en el simulador y probó listado, detalle, gesto de volver, horizontal e ícono. Commiteó el `Podfile.lock` y la integración de CocoaPods que generó `pod install`.
- **Nombre de la app:** en esa misma prueba el agente vio que el nombre en el inicio era "Pokedex" en iOS y "pokedex" en Android. Alejo pidió unificarlo a "Pokédex".
- **Lo que vio Alejo:** en el simulador en horizontal, el número de la tarjeta vieja se cortaba y el nombre no quedaba centrado. La tarjeta nueva lo resuelve: el número se achica si no entra y las tarjetas miden al menos 300 px.
- **Error que se escapó del PR-38 ([#59](https://github.com/aoalejo/draftea-pokedex/pull/59), PR-39):**
  - **Qué vio Alejo:** en su teléfono, el círculo no quedaba concéntrico con la punta redonda.
  - **Causa:** la forma se calculaba con el alto de la celda (120), pero el `Card` tiene 4 px de margen, así que la tarjeta visible mide 112.
  - **Por qué nadie lo vio:** el test del PR-38 miraba el radio declarado y no lo que se dibuja. Sonnet lo aprobó razonando sobre el código y los goldens.
  - **Arreglo:** el test nuevo mide los rectángulos ya dibujados. Falló antes del arreglo (4 px de desvío) y pasa después.
  - **Lección:** en layout, los tests tienen que medir lo dibujado, no los parámetros.
- **SC-004 medido por adb:** con el teléfono en modo avión y conectado por USB, el agente hizo las 5 aperturas en frío del listado y las 5 del detalle. Grabó la pantalla con `screenrecord` y midió los tiempos cuadro a cuadro con `ffmpeg`, sin que Alejo tuviera que cronometrar.
  - **Tropiezo 1:** el modo avión de MIUI había dejado el wifi prendido, así que la primera medición no habría sido sin conexión. El agente lo vio en la captura de pantalla y lo confirmó con adb antes de medir.
  - **Tropiezo 2:** las grabaciones mostraban la pantalla de inicio del teléfono, así que se borraron después de sacar los números.

Profiling de SC-009 en el Redmi:
- **Primero en debug, como piso.** Con el primer export, el agente notó que era una build debug (`isProfileBuild: false`). Lo anotó como medición preliminar y no como resultado.
- **Después en profile.** La app se corrió con `flutter run --profile`. El agente abrió DevTools directo en Performance en el panel del navegador, porque `flutter run` solo imprime el link. Alejo hizo el scroll y exportó.
- **Cómo se leyó el export:** el agente lo analizó con un script propio sobre `flutterFrames` (build y raster por cuadro, contra el presupuesto de la pantalla). No usó el promedio de fps que muestra DevTools.
- **Resultado:** 458 de 460 cuadros dentro de 16,7 ms. Los 2 lentos son del arranque de la grabación (`docs/MEASUREMENTS.md`).
- **Tropiezo en el camino:** en una corrida, apretar atrás en la pantalla raíz cerró la app y cortó la conexión con DevTools. Se relanzó.

Décima tanda (#59 a #62): el círculo de la tarjeta, el E2E en español y el nivel 3.

- **#59 · el círculo de la tarjeta:** el arreglo de los 4 px, con un test que mide lo dibujado.
- **E2E en español:** al correr el nivel 2 antes de entregar, fallaron los 45 tests. Desde el inglés (D39), la app arranca en el idioma del sistema y Chromium viene en inglés. Se fijó `es-AR` en Playwright y volvió a 45 de 45.
- **#60 a #62 · nivel 3:** primeras corridas reales contra el modelo local de Alejo (D45).
  - **#60:** el agente no sabía en qué puerto estaba la app.
  - **#61:** el presupuesto de pasos no alcanzaba.
  - **#62:** el agente gastaba los pasos en capturas que no ve.
  - **Resultado:** de 0 a 6 casos de 10 en PASS. Estos arreglos los implementó el agente coordinador directamente, por el horario, y cada uno pasó por la revisión de Sonnet.

### Otros errores del agente, en orden

- **Calidad de la spec:** las 4 fallas que el agente detectó con su propio checklist (ver etapa 2).
- **Valores arbitrarios en la spec inicial:** el corte en 1024 px y las páginas de 20 no salían de ninguna guía. Lo mostró la investigación de la etapa 4 (D6).
- **Spec inicial contradictoria:** incluía las formas alternativas en el listado y, a la vez, ponía "formas" fuera de alcance. El agente lo notó al explicar la pregunta de las variaciones (D9).
- **Reconstrucción del borrador:** el parche invertido sin contexto dejó una línea de la spec fuera de lugar. El agente lo detectó porque verificó línea por línea contra el diff revisado, no solo el contenido, y lo corrigió antes del commit.
- **Pedido incompleto a un subagente:** al lanzar la investigación, el agente no le pasó la decisión de no traducir nombres (D5, tomada en el mismo mensaje), y el subagente volvió recomendando traducir las habilidades. Se detectó al cruzar el informe con `DECISIONS.md` y se descartó.
- **Estimaciones de tamaño bajas en las fichas:** PR-02 y PR-22 superaron las 400 líneas, sobre todo por los tests. Lo detectó el conteo que hace cada Haiku antes de pushear (etapa 10).
- **Ficha T008 incompleta:** omitía dos campos de data-model.md. Lo detectó el Haiku que la implementaba, que preguntó en vez de adivinar.
- **Pedido que esquivaba un control de seguridad (lo frenó el clasificador de Claude Code):** al lanzar el runner del nivel 3, el agente principal le indicó al subagente cargar el archivo de entorno armando la ruta por partes, para que los hooks del repo no lo detectaran. El clasificador de permisos bloqueó el lanzamiento por "socavar la supervisión". El agente reconoció el error y rehízo el diseño: el runner lee solo variables de entorno del proceso y no carga archivos. También corrigió D38 y la ficha T058. La lección: un hook de seguridad se respeta; no se rodea.
- **Decisión tomada sin validar:** el agente indicó a Haiku usar negro puro como texto oscuro antes de consultarlo con Alejo. Era una decisión visual, así que le correspondía a Alejo, y la validó después (D31).

### Prompts y decisiones relevantes

- **`/speckit-specify`:** "Pokédex en Flutter (iOS, Android y Web) a partir de challenge/ENUNCIADO.md. Historias priorizadas: P1 listado online paginado con estados loading/error/empty e imagen sin N+1; P2 detalle desde /pokemon/{id}; P3 offline con datos persistidos; P4 responsive (2 layouts), landscape y navegación web con URLs. Fuera de alcance: búsqueda, favoritos, filtros por tipo, animaciones elaboradas."
- **Regla de trabajo:** "toda decisión de arquitectura debo validarla yo" (Alejo, 4/12).

</details>
