import { defineConfig, devices } from '@playwright/test';

// Build web con la semántica activada: `fvm flutter build web --release
// --no-web-resources-cdn --dart-define=E2E=true` (D19). El servidor solo
// escucha en localhost.
const PORT = 8080;

export default defineConfig({
  testDir: './level2',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL: `http://localhost:${PORT}`,
    video: 'on',
    // Los casos están escritos en español. Desde D39 la app arranca en el idioma
    // del sistema, y Chromium de Playwright viene en inglés.
    locale: 'es-AR',
  },
  projects: [
    // Mediciones de tiempo: primero, en serie y sin otros workers (ver level2/timing.spec.ts).
    {
      name: 'perf',
      testMatch: /timing\.spec\.ts/,
      fullyParallel: false,
      use: { ...devices['Desktop Chrome'] },
    },
    // Mediciones de los criterios de éxito (docs/MEASUREMENTS.md): `npm run measure`, fuera de `npm test`.
    {
      name: 'measure',
      testDir: './measure',
      testMatch: /measure\.spec\.ts/,
      fullyParallel: false,
      use: { ...devices['Desktop Chrome'], video: 'off' },
    },
    {
      name: 'chromium',
      testIgnore: /timing\.spec\.ts/,
      dependencies: ['perf'],
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  webServer: {
    command: `python3 -m http.server ${PORT} -d ../build/web`,
    url: `http://localhost:${PORT}`,
    reuseExistingServer: !process.env.CI,
  },
});
