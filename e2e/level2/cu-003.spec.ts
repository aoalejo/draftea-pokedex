import { test, expect } from '@playwright/test';
import {
  cardNumbers,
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

  test('con teclado, Tab hasta la primera tarjeta y Enter abre su detalle', async ({ page }) => {
    await openList(page);
    // El listado tiene que estar quieto antes de tabular: si sigue cargando o reacomodándose, el orden de foco cambia.
    let previous = '';
    await expect
      .poll(
        async () => {
          const now = (await cardNumbers(page)).join(',');
          const stable = now !== '' && now === previous;
          previous = now;
          return stable;
        },
        { timeout: 10_000, intervals: [300] },
      )
      .toBe(true);

    // Tab desde el inicio: primero "Refrescar", después la primera tarjeta. Máximo 5 pasos.
    const focusedName = () => page.evaluate(() => document.activeElement?.textContent ?? '');
    // Cada Tab se espera por condición: el foco tiene que cambiar antes de la siguiente tecla.
    // Sin esa espera, Flutter a veces pierde el Tab y el foco queda en "Refrescar".
    let focused = await focusedName();
    for (let press = 0; press < 5 && !focused.startsWith('Bulbasaur, número 1'); press++) {
      await page.keyboard.press('Tab');
      await expect.poll(focusedName, { timeout: 2_000 }).not.toBe(focused);
      focused = await focusedName();
    }
    expect(focused, 'el foco llegó a la primera tarjeta').toMatch(/^Bulbasaur, número 1/);

    await page.keyboard.press('Enter');
    await expect(page).toHaveURL(/#\/pokemon\/1$/);
    await expect(page.getByText('#001').first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByText('Bulbasaur', { exact: true }).first()).toBeVisible();
  });
});
