# Pokédex (Draftea challenge) Constitution

## Core Principles

### I. Alcance chico, bien resuelto (NON-NEGOTIABLE)
El timebox es de **1 día de desarrollo efectivo** y la entrega vence el **vie 4/12/2026 a las 15:59 (ART)**. Todo lo que no esté en el enunciado (`challenge/ENUNCIADO.md`) es opcional y va a "Pendientes" del README, no al código. Ante la duda entre una feature más o terminar bien una existente, se termina la existente. Cada spec declara qué queda fuera.

### II. Capas desacopladas, dependencias hacia adentro
Tres capas por feature: `presentation` (widgets + Cubits) → `domain` (entidades y contratos de repositorio, Dart puro, sin Flutter ni paquetes de red o almacenamiento) → `data` (fuentes remota y local, DTOs, implementación del repositorio). La UI nunca toca HTTP ni el almacenamiento; los Cubits solo hablan con interfaces del dominio. Las dependencias se inyectan por constructor (sin service locators globales ni singletons ocultos).

### III. Estado con Cubit, explícito y testeable
El estado se maneja **solo con Cubit (flutter_bloc)**, como exige el enunciado. Cada pantalla tiene estados explícitos e inmutables (loading, success, empty, error y, donde aplique, "mostrando caché sin conexión"), comparables por valor. Los efectos (red, disco) viven en el repositorio; el Cubit orquesta y emite. Nada de `setState` para estado de negocio.

### IV. Offline primero en la lectura, remoto como fuente de verdad
La app muestra lo persistido al instante y lo reemplaza con lo remoto cuando llega (cache-then-network). La API es de solo lectura, así que ante conflicto **gana el remoto**. Lo cacheado lleva `schemaVersion` y `fetchedAt`; un cambio de esquema invalida la caché. El almacenamiento elegido debe funcionar igual en mobile y en web.

### V. Pocos requests, imágenes sin N+1
El listado no dispara un request por ítem. El id se obtiene de la URL de cada resultado y la imagen se arma a partir del id. El detalle se pide solo al abrirlo y se cachea.

### VI. Tests donde está el riesgo
Obligatorio: tests unitarios de los Cubits (transiciones con `bloc_test`), del repositorio (online, offline con caché, offline sin caché, error) y del parseo de DTOs; al menos un widget test de los estados de la lista. Los tests no usan red real. `flutter analyze` sin warnings y `flutter test` en verde antes de cada commit.

### VII. Commits chicos y legibles
Conventional Commits (`feat:`, `fix:`, `test:`, `refactor:`, `docs:`, `chore:`), un cambio lógico por commit, en imperativo y en inglés, con scope cuando ayuda (`feat(list): …`). Los commits cuentan la historia del proyecto: el revisor los va a leer.

## Restricciones técnicas

- Flutter **3.35.7** fijado con FVM (`.fvmrc`); todos los comandos van con `fvm flutter …`.
- Plataformas: iOS, Android y Web (Chrome). Responsive con al menos 2 layouts por ancho (mobile y tablet/desktop) y landscape.
- Navegación con URLs reales en web (botón atrás y deep link al detalle).
- Sin claves ni secretos: la PokéAPI es pública.
- Dependencias: solo las que se justifiquen en `plan.md`. Preferir paquetes mantenidos y compatibles con web.

## Flujo de trabajo y calidad

- Spec-Driven Development con Spec Kit: `/speckit-specify` → `/speckit-clarify` (si hay ambigüedad) → `/speckit-plan` → `/speckit-tasks` → `/speckit-analyze` → `/speckit-implement`.
- Cada decisión de arquitectura relevante queda en `docs/DECISIONS.md` (contexto, decisión, alternativa descartada), porque alimenta las respuestas del README.
- El uso de IA se documenta en `docs/AI_USAGE.md`: qué se delegó, cómo se verificó y qué errores del agente se detectaron.
- Definition of Done de cada tarea: compila, `fvm flutter analyze` limpio, tests en verde, probado en al menos una plataforma, commit hecho.

## Governance

Esta constitución manda sobre cualquier otra práctica del repo. Si una tarea la contradice, se corrige la tarea, no la constitución. Cambiarla requiere dejar el motivo en `docs/DECISIONS.md`.

**Version**: 1.0.0 | **Ratified**: 2026-12-02 | **Last Amended**: 2026-12-02
