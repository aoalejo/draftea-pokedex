# CLAUDE.md · Pokédex (challenge técnico de Draftea)

Guía para Claude Code en este repo. Leela entera antes de tocar código.

## Qué es esto

Challenge técnico para el puesto **Senior Mobile Engineer (Flutter)** de Draftea: una Pokédex en Flutter para **iOS, Android y Web**, con datos de la PokéAPI, listado paginado, detalle, **soporte offline** y estado con **Cubit**.

- **Enunciado completo:** `challenge/ENUNCIADO.md` (es la fuente de verdad del alcance).
- **Principios no negociables:** `.specify/memory/constitution.md`.
- **Timebox:** 1 día de desarrollo efectivo. **Entrega: viernes 4/12/2026, 15:59 (hora de Argentina).** Apuntar a terminar el jueves a la noche y dejar el viernes a la mañana para README, pruebas en dispositivos y revisión de commits.
- **Quién evalúa:** el equipo de ingeniería, que después hace una entrevista técnica sobre **cómo lo hiciste y cómo lo pensaste**. La empresa trabaja AI-first y fomenta usar IA: lo que se evalúa es el criterio, no si escribiste cada línea a mano.

## Cómo trabajamos: Spec Kit + grill-with-docs

**Toda decisión de arquitectura la valida Alejo.** El agente propone (con su recomendación y la alternativa que descarta) y espera la respuesta; nunca la deja como decidida en la spec, el plan, un ADR ni el código. Los valores por defecto que el agente toma en una spec son propuestas pendientes hasta el siguiente grill.

No se escribe código de features sin spec, plan y tareas. Orden:

1. `/speckit-constitution`: ya está escrita. Solo se toca si cambia un principio (y se anota en `docs/DECISIONS.md`).
2. `/speckit-specify`: una sola feature, "Pokédex con listado paginado, detalle y offline", a partir de `challenge/ENUNCIADO.md`. Historias priorizadas (P1 listado online, P2 detalle, P3 offline, P4 responsive/web/landscape) y una sección explícita de **fuera de alcance**.
3. `/grill-with-docs` sobre la spec (reemplaza a `/speckit-clarify`): entrevista por rondas, una pregunta numerada por decisión con la recomendación del agente. Lo que Alejo responde se escribe en la spec en el momento.
4. `/speckit-plan`: stack, estructura de carpetas, modelo de datos, contratos de repositorio, estrategia de caché y de imágenes, plan de tests. Cada dependencia justificada. El agente arma un borrador y **cada decisión de arquitectura pasa por un `/grill-with-docs`** antes de que el plan se dé por cerrado.
5. `/speckit-tasks`: tareas chicas (≤ 1 h cada una), ordenadas para tener **algo entregable lo antes posible**: primero el listado online con estados, después detalle, después offline, después responsive y web, al final pulido.
6. `/speckit-analyze`: consistencia entre spec, plan, tareas y constitución antes de implementar.
7. `/speckit-implement`: tarea por tarea, con tests y un commit por tarea.

Skills de grill (de [mattpocock/skills](https://github.com/mattpocock/skills), MIT, fijadas al commit `447ca70`): `grill-with-docs` solo invoca `grilling` (la entrevista) y `domain-modeling` (glosario y ADRs). En este repo el glosario va en `docs/GLOSSARY.md` (no en `CONTEXT.md`), y los ADRs en `docs/adr/`, enlazados desde `docs/DECISIONS.md`.

Si el tiempo aprieta, se recorta alcance en la spec (y se anota en "Pendientes" del README); nunca se saltea el paso de tests de Cubits y repositorio.

## Stack y comandos

- Flutter **3.35.7** con **FVM** (`.fvmrc`). Siempre `fvm flutter …` y `fvm dart …`. Si `fvm` no está en el PATH: `~/fvm/versions/3.35.7/bin/flutter`.
- Comandos habituales:
  - `fvm flutter pub get`
  - `fvm flutter analyze`
  - `fvm flutter test` (y `fvm flutter test --coverage` antes de entregar)
  - `fvm flutter run -d chrome` · `fvm flutter run -d <ios-sim>` · `fvm flutter run -d <android-emulator>`
  - `fvm flutter build web --release` para probar la web compilada.
- Paquetes sugeridos (confirmarlos en `/speckit-plan`, no agregarlos antes):
  - `flutter_bloc` + `equatable` (estado; Cubit es obligatorio).
  - `http` o `dio` (red; el cliente se inyecta para poder testear).
  - `hive_ce` + `hive_ce_flutter` o similar (caché que funciona en mobile y en web vía IndexedDB).
  - `go_router` (URLs en web: `/` y `/pokemon/:id`, botón atrás y deep links).
  - `cached_network_image` (imágenes en mobile; en web el navegador cachea).
  - `connectivity_plus` (opcional: banner "sin conexión"; la verdad es el error de red, no el plugin).
  - Tests: `bloc_test`, `mocktail`.

## Arquitectura esperada

```
lib/
  app/                  # MaterialApp.router, tema, rutas, inyección de dependencias
  core/                 # http client, errores tipados, utilidades (sin lógica de negocio)
  features/pokedex/
    domain/             # Pokemon, PokemonDetail, PokemonPage, PokemonRepository (abstracto). Dart puro.
    data/               # PokeApiRemoteDataSource, PokemonLocalDataSource, DTOs, PokemonRepositoryImpl
    presentation/       # PokemonListCubit, PokemonDetailCubit, pages/, widgets/
test/                   # espejo de lib/
```

Reglas:
- `domain` no importa Flutter, `http`, `dio` ni `hive`.
- Los Cubits dependen de `PokemonRepository` (interfaz), nunca de las fuentes de datos.
- Estados inmutables con `Equatable` (o `sealed class` + `==`). Nada de `bool isLoading` sueltos que puedan contradecirse.
- Errores tipados (`NetworkFailure`, `NotFoundFailure`, `UnexpectedFailure`); la UI muestra mensajes humanos y un botón de reintentar.

## Modo de trabajo
- Antes de cada comando de Spec Kit (specify, plan, tasks) hay una ronda de preguntas con la skill `grilling`; las decisiones las toma Alejo.
- Nunca pasar al siguiente comando de Spec Kit sin su OK explícito.
- Las decisiones se registran en docs/DECISIONS.md.
- Cuando el grill trate el esquema visual (tipografía, colores, layouts, pulido), cada opción viene con un mockup HTML simple en `docs/mockups/` que muestre lo que se propone.
- Los HTML de los mockups los arma un subagente Haiku, en paralelo cuando son varios. El agente principal escribe el pedido de cada uno y revisa el resultado en el navegador antes de mostrarlo.
- **Implementación con agentes:**
  - Cada tarea de `tasks.md` tiene que estar definida al punto de que un agente Haiku la implemente sin adivinar: caso de uso, definición de éxito verificable, archivos que toca y tamaño estimado.
  - Un agente Sonnet revisa cada PR y, con su aprobación, el agente principal lo mergea. A Alejo solo se le escalan los hallazgos que piden una decisión suya (D33); mientras tanto se sigue con lo que no dependa de ella.
  - Las iteraciones son chicas: cada PR apunta a menos de 400 líneas y se parte recién si llega a 500 (D29).
  - Cómo se cuentan las líneas y cómo se arman los PRs se define en la ronda de orden y recortes, antes de `/speckit-tasks`.

## Decisiones clave ya pensadas (validarlas en el plan)

- **Imágenes sin N+1:** cada resultado del listado trae `url` (`…/pokemon/25/`). Se extrae el id de ahí y la imagen se arma como `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/{id}.png` (o `…/sprites/pokemon/{id}.png` para el thumbnail chico). Cero requests extra. **Verificar en web** que la imagen carga (CORS) y que hay placeholder y fallback de error.
- **Paginación:** `limit=20` (o 30), `offset` creciente, scroll infinito con "cargar más" de respaldo; se para cuando `next == null`. Evitar requests duplicados si llega otro evento de scroll mientras carga.
- **Offline:** se guardan las páginas ya vistas del listado y los detalles abiertos, con `schemaVersion` y `fetchedAt`. Flujo (decidido en D2 de `docs/DECISIONS.md`): si lo guardado está vigente (24 h, lo que declara la API) se muestra sin consultar; si venció, se muestra y se revalida, y si llega algo nuevo se reemplaza y se guarda; si falla sin caché, estado de error con reintentar. El aviso "Sin conexión, datos descargados hace XX horas" depende del estado de red, no de si hubo consulta. Deslizar para refrescar fuerza la consulta. Remoto gana siempre (la API es de solo lectura).
- **Responsive:** breakpoint (p. ej. 600 y 1024 px). Mobile: lista de una columna → detalle en otra pantalla. Tablet/desktop: grilla y, si da el tiempo, master-detail. Landscape: grilla con más columnas. En web: hover, cursor de mano, scroll con rueda, ancho máximo de contenido.
- **Detalle "relevante":** imagen grande, número, tipos, altura y peso, stats base con barras, habilidades.

## Calidad y pruebas

- TDD donde rinde: escribir primero los tests del repositorio (online, offline con caché, offline sin caché, error) y de los Cubits (`bloc_test`).
- Tests sin red real: fuentes de datos falsas o `mocktail`. Fixtures JSON reales de la PokéAPI en `test/fixtures/`.
- Al menos un widget test que recorra loading → lista y loading → error → reintentar.
- Antes de cada commit: `fvm flutter analyze` sin warnings y `fvm flutter test` en verde.
- Probar a mano en **Chrome y en al menos una plataforma mobile** antes de entregar, incluido modo avión (o DevTools offline en web) y landscape.

## Git

- Repo con rama principal `main`. Spec Kit crea una rama por feature; al terminar se mergea a `main`.
- **Conventional Commits** en inglés e imperativo: `feat(list): paginate with infinite scroll`, `test(repository): cover offline fallback`, `docs(readme): answer offline questions`.
- **Un commit por tarea** de `tasks.md`, con tests en verde. Nada de commits gigantes tipo "wip" o "final". El README tiene que poder explicar la estructura de commits, así que mantenela prolija desde el primero.
- No reescribir historia ya compartida.

## Documentación viva (alimenta el README)

- `docs/DECISIONS.md`: cada decisión relevante en 3 líneas (contexto, decisión, alternativa descartada y por qué).
- `docs/AI_USAGE.md`: cómo se usó la IA (spec → plan → tareas → implementación con revisión), qué se verificó a mano y **qué errores del agente se detectaron y cómo**. Actualizarlo al cerrar cada etapa.
- `README.md`: instrucciones para correr en mobile y web, y las **9 respuestas obligatorias** del enunciado (ver la plantilla ya creada). Se completa al final, pero las notas se van juntando en `docs/`.

## Checklist de entrega (viernes a la mañana)

- [ ] Funciona online en Chrome, iOS y Android (o al menos dos de las tres, documentado).
- [ ] Offline: con datos ya vistos se ven lista y detalle; sin datos, error con reintentar.
- [ ] Estados loading / empty / error visibles y probados.
- [ ] Responsive (2 layouts) y landscape verificados.
- [ ] `fvm flutter analyze` limpio, `fvm flutter test` en verde, cobertura reportada.
- [ ] README con instrucciones y las 9 respuestas; `docs/` actualizado.
- [ ] Historia de commits limpia y con convención.
- [ ] Repo público (o zip) y aviso a Vicente por LinkedIn.

## Qué no hacer

- No agregar features fuera del enunciado (favoritos, búsqueda, animaciones elaboradas) hasta que el alcance obligatorio esté terminado y probado; si sobra tiempo, primero tests y README.
- No commitear el enunciado original (`challenge/` está en `.gitignore`).
- No dejar `print` de debug ni código comentado.
