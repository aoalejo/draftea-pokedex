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
