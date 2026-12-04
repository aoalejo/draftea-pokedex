import { test, expect, type Locator, type Page } from '@playwright/test';
import {
  cardOf,
  distinctInOrder,
  expectPikachuDetail,
  openList,
  scrollUntilOnScreen,
  walkList,
  waitForServiceWorker,
} from './support';

// CU-005 · Offline con datos vistos: lista y detalle (casos/CU-005.md).
// La build sirve su service worker, que deja abrir la app sin red; IndexedDB (Hive, D11) guarda lo visto.
// Por eso todo ocurre en el mismo contexto: "cerrar la app" = cerrar la página y abrir otra.

const SEEN = 3 * 30;
const STRIP = /Sin conexión, datos descargados (hace|recién)/;

/** Con red: 3 páginas del listado y los detalles de Pikachu y Bulbasaur abiertos. */
async function seeDataOnline(page: Page): Promise<void> {
  await openList(page);
  await waitForServiceWorker(page);
  await walkList(page, (seen) => distinctInOrder(seen).includes(SEEN));

  // La lista queda al fondo: Pikachu y Bulbasaur están hacia arriba.
  for (const [name, number] of [
    ['Pikachu', 25],
    ['Bulbasaur', 1],
  ] as const) {
    const card: Locator = cardOf(page, name, number);
    await scrollUntilOnScreen(page, card, 80, -400);
    await card.click();
    await expect(page.getByText(`#${String(number).padStart(3, '0')}`).first()).toBeVisible({
      timeout: 15_000,
    });
    await page.goBack();
    await expect(card).toBeVisible();
  }
}

test.describe('CU-005 · Offline con datos vistos', () => {
  test.setTimeout(180_000);

  test('sin red, el listado y los detalles vistos se abren con la franja de antigüedad', async ({
    page,
    context,
  }) => {
    await seeDataOnline(page);
    await page.close();
    await context.setOffline(true);

    const offline = await context.newPage();
    await offline.goto('/');
    // Tiempos de SC-004: en level2/timing.spec.ts (proyecto perf).
    await expect(cardOf(offline, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
    await expect(offline.getByText(STRIP).first()).toBeVisible();

    await walkList(offline, (seen) => distinctInOrder(seen).includes(SEEN));
    await scrollUntilOnScreen(offline, cardOf(offline, 'Pikachu', 25), 80, -400);
    await cardOf(offline, 'Pikachu', 25).click();

    await expect(offline).toHaveURL(/#\/pokemon\/25$/);
    await expect(offline.getByText(STRIP).first()).toBeVisible();
    await expect(offline.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
  });

  test('al volver la red, la franja pasa a "Conexión restablecida" y "Actualizar" la quita', async ({
    page,
    context,
  }) => {
    await seeDataOnline(page);
    await page.close();
    await context.setOffline(true);

    const offline = await context.newPage();
    await offline.goto('/');
    await expect(offline.getByText(STRIP).first()).toBeVisible({ timeout: 15_000 });

    await context.setOffline(false);
    await expect(offline.getByText('Conexión restablecida').first()).toBeVisible({ timeout: 10_000 });
    await offline.getByRole('button', { name: 'Actualizar' }).click();
    await expect(offline.getByText('Conexión restablecida')).toHaveCount(0, { timeout: 15_000 });
  });

  test('recargar /#/pokemon/25 sin red abre el detalle guardado con la franja (D3, V12)', async ({
    page,
    context,
  }) => {
    await seeDataOnline(page);
    await scrollUntilOnScreen(page, cardOf(page, 'Pikachu', 25), 80, 400);
    await cardOf(page, 'Pikachu', 25).click();
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });

    await context.setOffline(true);
    await page.reload();

    await expectPikachuDetail(page);
    await expect(page.getByText(STRIP).first()).toBeVisible();
  });

  test('paginar más allá de lo guardado, sin red, ofrece reintentar en el pie', async ({
    page,
    context,
  }) => {
    // Mismo desvío que CU-002: el texto del pie no llega al árbol semántico; se asserta el botón.
    await seeDataOnline(page);
    await page.close();
    await context.setOffline(true);

    const offline = await context.newPage();
    await offline.goto('/');
    await expect(cardOf(offline, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });

    await walkList(offline, () => false, 60);
    await expect(offline.getByRole('button', { name: 'Reintentar' }).first()).toBeVisible();
  });
});
