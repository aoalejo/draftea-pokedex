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
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  webServer: {
    command: `python3 -m http.server ${PORT} -d ../build/web`,
    url: `http://localhost:${PORT}`,
    reuseExistingServer: !process.env.CI,
  },
});
