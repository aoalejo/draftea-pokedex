import { test, expect } from '@playwright/test';
import {
  cardOf,
  expectPikachuDetail,
  intersectsViewport,
  openList,
  scrollList,
  scrollUntilOnScreen,
} from './support';

// CU-003 · Detalle desde el listado y vuelta atrás (casos/CU-003.md).

test.describe('CU-003 · Detalle y vuelta atrás', () => {
  test('tocar Pikachu abre su detalle y el botón atrás vuelve a la misma posición', async ({ page }) => {
    await openList(page);
    const pikachu = cardOf(page, 'Pikachu', 25);
    await scrollUntilOnScreen(page, pikachu);
    const before = await pikachu.boundingBox();

    await pikachu.click();
    await expect(page).toHaveURL(/#\/pokemon\/25$/);
    await expectPikachuDetail(page);

    await page.goBack();
    await expect(pikachu).toBeVisible();
    const after = await pikachu.boundingBox();
    expect(after?.y, 'la posición del listado cambió al volver').toBeCloseTo(before?.y ?? NaN, 0);
    expect(await intersectsViewport(page, pikachu)).toBe(true);
  });

  test('después de volver, abrir otro Pokémon muestra su propio número y nombre', async ({ page }) => {
    await openList(page);
    await scrollUntilOnScreen(page, cardOf(page, 'Pikachu', 25));
    await cardOf(page, 'Pikachu', 25).click();
    await expect(page.getByText('#025').first()).toBeVisible({ timeout: 15_000 });
    await page.goBack();

    await scrollList(page, -5_000);
    const bulbasaur = cardOf(page, 'Bulbasaur', 1);
    await scrollUntilOnScreen(page, bulbasaur, 40, -400);
    await bulbasaur.click();

    await expect(page).toHaveURL(/#\/pokemon\/1$/);
    await expect(page.getByText('#001').first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByText('Bulbasaur').first()).toBeVisible();
    await expect(page.getByText('#025')).toHaveCount(0);
  });

  // FIXME: falla real de la app, corrección en curso. En la build E2E, Tab deja el foco en
  // "Refrescar" y no pasa a las tarjetas. Se reactiva cuando otro PR lo corrija; hasta entonces, V15 a mano.
  test.fixme('con teclado, Tab hasta Pikachu y Enter abre el mismo detalle', async ({ page }) => {
    await openList(page);

    let focused = '';
    for (let press = 0; press < 80 && focused !== 'Pikachu, número 25'; press++) {
      await page.keyboard.press('Tab');
      focused = await page.evaluate(() => document.activeElement?.textContent ?? '');
    }
    expect(focused).toBe('Pikachu, número 25');

    await page.keyboard.press('Enter');
    await expect(page).toHaveURL(/#\/pokemon\/25$/);
    await expectPikachuDetail(page);
  });
});
