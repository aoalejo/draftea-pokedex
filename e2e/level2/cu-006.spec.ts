import { test, expect, type Route } from '@playwright/test';
import { cardOf } from './support';

// CU-006 · Offline sin datos: error y reintentar (casos/CU-006.md).
// Perfil limpio (contexto nuevo, sin IndexedDB) y la PokéAPI bloqueada, como en DevTools.
// La app carga desde localhost; solo se corta el host de datos, así que la pantalla de error es real.

const DATA_HOST = 'https://pokeapi.co/**';

test.describe('CU-006 · Sin datos y sin red', () => {
  test('el listado muestra un error en lenguaje llano y "Reintentar" vuelve a fallar sin romperse', async ({
    page,
    context,
  }) => {
    await context.route(DATA_HOST, (route: Route) => route.abort());
    await page.goto('/');

    await expect(page.getByText('No hay conexión').first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByText('Revisá tu conexión y volvé a intentar.').first()).toBeVisible();

    await page.getByRole('button', { name: 'Reintentar' }).first().click();
    await expect(page.getByText('No hay conexión').first()).toBeVisible({ timeout: 15_000 });
    await expect(cardOf(page, 'Bulbasaur', 1)).toHaveCount(0);
  });

  test('"Reintentar" con la red de vuelta carga el listado', async ({ page, context }) => {
    await context.route(DATA_HOST, (route: Route) => route.abort());
    await page.goto('/');
    await expect(page.getByText('No hay conexión').first()).toBeVisible({ timeout: 15_000 });

    await context.unroute(DATA_HOST);
    await page.getByRole('button', { name: 'Reintentar' }).first().click();

    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
  });

  test('tocar "Reintentar" muchas veces seguidas no dispara consultas en paralelo', async ({
    page,
    context,
  }) => {
    let inFlight = 0;
    let maxInFlight = 0;
    let finished = 0;
    await context.route(DATA_HOST, async (route: Route) => {
      inFlight += 1;
      maxInFlight = Math.max(maxInFlight, inFlight);
      await new Promise((resolve) => setTimeout(resolve, 300));
      inFlight -= 1;
      finished += 1;
      await route.abort();
    });
    await page.goto('/');
    await expect(page.getByText('No hay conexión').first()).toBeVisible({ timeout: 15_000 });

    const retry = page.getByRole('button', { name: 'Reintentar' }).first();
    for (let tap = 0; tap < 6; tap++) {
      await retry.click({ force: true });
    }
    // Espera a que terminen los pedidos disparados por los toques: sin pedidos en vuelo y al menos uno cerrado.
    await expect.poll(() => finished).toBeGreaterThan(0);
    await expect.poll(() => inFlight).toBe(0);

    expect(maxInFlight).toBeLessThanOrEqual(1);
  });

  test('sin datos y sin red, abrir un detalle no visto muestra que hace falta conexión, con "Reintentar"', async ({
    page,
    context,
  }) => {
    await context.route(DATA_HOST, (route: Route) => route.abort());
    await page.goto('/#/pokemon/25');

    await expect(page.getByText('No hay conexión').first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByRole('button', { name: 'Reintentar' }).first()).toBeVisible();

    await context.unroute(DATA_HOST);
    await page.getByRole('button', { name: 'Reintentar' }).first().click();
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
  });
});
