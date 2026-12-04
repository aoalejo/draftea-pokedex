import { test, expect, type Page } from '@playwright/test';
import { cardOf, expectPikachuDetail, trackPokeApi } from './support';

// CU-004 · Deep link en web a /#/pokemon/25 (casos/CU-004.md).
// Las rutas inválidas no consultan la red: el id se valida antes de pedir nada (D13, data-model).

const NOT_FOUND = 'Pokémon no encontrado';

async function expectNotFound(page: Page): Promise<void> {
  await expect(page.getByText(NOT_FOUND).first()).toBeVisible({ timeout: 15_000 });
}

test.describe('CU-004 · Deep link del detalle', () => {
  test('/#/pokemon/25 abre Pikachu con su detalle completo', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await page.goto('/#/pokemon/25');

    await expectPikachuDetail(page);
    expect(requests.some((url) => url.endsWith('/pokemon/25/'))).toBe(true);
  });

  test('/#/pokemon/abc muestra "no encontrado" sin consultar la red', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await page.goto('/#/pokemon/abc');

    await expectNotFound(page);
    expect(requests).toEqual([]);
  });

  test('/#/pokemon/99999 muestra "no encontrado" con un camino para volver al listado', async ({ page }) => {
    await page.goto('/#/pokemon/99999');
    await expectNotFound(page);

    await page.getByRole('button', { name: 'Ir al listado' }).click();
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
  });

  for (const route of ['/#/pokemon/0', '/#/pokemon/%2025', '/#/pokemon/1026']) {
    test(`${route} no abre un Pokémon equivocado`, async ({ page }) => {
      await page.goto(route);

      await expectNotFound(page);
      await expect(page.getByText('#025')).toHaveCount(0);
    });
  }
});
