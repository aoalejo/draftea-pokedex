# E2E · Pokédex

Harness de Playwright (Node 22 y TypeScript) que corre contra la build web de la app (D19).
Los casos de uso viven en `casos/`. Por ahora el nivel 2 solo tiene el caso trivial de `level2/smoke.spec.ts`.

## Cómo correrlo

Desde la raíz del repo:

```bash
fvm flutter build web --release --no-web-resources-cdn --dart-define=E2E=true
cd e2e
npm install
npx playwright install chromium
npm test
```

`npm test` levanta `python3 -m http.server 8080 -d ../build/web` (si no hay un servidor ya corriendo en ese puerto) y ejecuta los tests de `level2/`.

- El flag `E2E` activa la semántica de Flutter. Sin él, la UI se dibuja en canvas y Playwright no encuentra elementos por rol ni por etiqueta.
- Cada test graba video (`video: 'on'`). Los resultados quedan en `test-results/` y el reporte HTML en `playwright-report/`; ambos están ignorados por git.
- El harness navega solo a `localhost`.

## Nivel 3: agente con LLM (`npm run agent`)

Un LLM compatible con OpenAI recorre los casos de `casos/` como un usuario (D19, D38) y deja un veredicto `PASS`, `FAIL` o `BLOCKED` por caso. Corre contra la build con `E2E=true` (ver arriba; `tool/build_web.sh --dart-define=E2E=true` también sirve).

La configuración sale **solo de `process.env`**: el runner no carga ningún archivo. Exportá las variables en tu shell antes de correrlo; la lista está en `.env.example` (`LLM_BASE_URL`, `LLM_API_KEY`, `LLM_MODEL`, `LLM_THINKING`, `LLM_MAX_PARALLEL`).

```bash
cd e2e
npm run agent            # todos los casos
npm run agent CU-001     # solo algunos
npm run test:agent       # test del runner con un LLM falso en localhost
```

- Si faltan `LLM_BASE_URL`, `LLM_API_KEY` o `LLM_MODEL`, avisa y corre solo el nivel 2.
- Límites por caso: 75 pasos y 10 minutos (si se agotan, el veredicto es `BLOCKED`). Con 25 pasos y 3 minutos, el modelo local se cortaba antes de decidir en 8 de 10 casos. Un veredicto que no se reconoce cuenta como `FAIL`.
- Hasta `LLM_MAX_PARALLEL` casos a la vez (4 por defecto), cada uno en su contexto de navegador. Cada paso manda solo el árbol de accesibilidad recortado, el caso y un resumen corto.
- La navegación solo se permite dentro del origen de la app (`APP_URL`, por defecto `http://localhost:8091/`, que tiene que ser local); cualquier otra URL, incluso otro puerto de localhost, se rechaza. El agente recibe esa dirección en cada paso.
- Usa su propio puerto (8091) para no compartir el servidor del nivel 2, que se apaga al terminar.
- La clave nunca se escribe en reportes ni en la salida.
- Salida en `out/` (ignorada por git): `report.html`, `videos/` y `shots/`.

## Nivel 3: resultados y próximos pasos (D45)

Se corrió cuatro veces el 4/12 contra un modelo local (Qwen 35B, 3B activos), con arreglos al harness entre corridas:

| Corrida | Resultado | Qué se arregló después |
|---|---|---|
| 1 | 0 PASS | El prompt no decía dónde estaba la app (fue a otros puertos) y compartía el puerto 8080 con el nivel 2 (#60). |
| 2 | 1 PASS, 1 FAIL, 8 BLOCKED | 25 pasos y 3 minutos no alcanzaban; CU-001 no aclaraba que la segunda página se pide antes (#61). |
| 3 | 4 PASS, 1 FAIL, 3 BLOCKED | Los BLOCKED gastaban los pasos en capturas que el modelo no ve. Se sumaron el aviso, el contador de pasos con cierre y el caso dentro del reporte (#62). |
| 4 (solo los que faltaban) | 1 PASS, 3 BLOCKED | Todos cerraron solos, explicando qué herramienta les faltó. |

Mejor resultado por caso: **PASS** en CU-001, 003, 004, 005, 006 y 007; **BLOCKED** en CU-002 (no hay herramienta de scroll), CU-008 (el árbol no tiene columnas ni posiciones) y CU-009 (no puede ver pedidos de imágenes ni medir tamaños); CU-010, pendiente. Ningún resultado marcó un bug de la app: el FAIL de CU-002 en la corrida 3 se verificó a mano con Playwright y el pie con "Reintentar" aparece.

**Rol:** no es un gate de CI. Es una regresión exploratoria para correr fuera de horario y leer "qué salió mal o distinto"; el gate es el nivel 2.

**Próximos pasos:**
1. Herramienta `scroll`, para CU-002.
2. Visión: un modelo con visión y capturas enviadas al modelo, para CU-007, 008 y 009.
3. Herramienta `network_log`, para CU-009 y CU-010.
4. Una corrida con un modelo más capaz, para separar lo que es del modelo de lo que es del harness.
5. Casos escritos para el agente: separar lo verificable con el árbol de lo visual, y sin tiempos.
