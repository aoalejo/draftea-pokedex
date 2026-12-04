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
