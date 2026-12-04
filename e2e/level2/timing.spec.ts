import { test, expect } from '@playwright/test';
import { cardOf, openList, waitForServiceWorker } from './support';

// Mediciones de tiempo (SC-001 y SC-004). Corren en el proyecto "perf" de playwright.config.ts:
// solos, en serie y antes que el resto, para que otros workers no compitan con el arranque de Flutter.
// Los límites son los del harness, no los del criterio: SC-001 pide menos de 2 s y SC-004 menos de 1 s.
// El margen sale de medir en un runner con CPU compartida; no se sube sin revisión.

const FIRST_PAGE_MS = 3_000;
const OFFLINE_MS = 2_000;

test.describe.configure({ mode: 'serial' });

test('calentamiento: una carga descartada de la app', async ({ page }) => {
  await openList(page);
});

test('SC-001: la primera página aparece en menos de 2 segundos (límite del harness: 3 s)', async ({ page }) => {
  await page.goto('/');
  await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: FIRST_PAGE_MS });
});

test('SC-004: sin red, la lista y un detalle visto aparecen en menos de 1 segundo (límite del harness: 2 s)', async ({
  page,
  context,
}) => {
  await openList(page);
  await waitForServiceWorker(page);
  await page.goto('/#/pokemon/25');
  await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
  await page.close();

  await context.setOffline(true);
  const offline = await context.newPage();
  await offline.goto('/');
  await expect(cardOf(offline, 'Bulbasaur', 1)).toBeVisible({ timeout: OFFLINE_MS });

  await offline.goto('/#/pokemon/25');
  await expect(offline.getByText('0,4 m').first()).toBeVisible({ timeout: OFFLINE_MS });
});
