import { test, expect, type Locator, type Page } from '@playwright/test';
import { cardNumbers, cards, cardOf, cardsFitViewport, openList } from './support';

// CU-007 · Responsive: anchos de escritorio y móvil (casos/CU-007.md).
// Grilla (700 px en adelante) y detalle: ya en base. Se verifica que ninguna tarjeta ni el detalle se salga de la ventana,
// que haya una sola columna en 400 px y que la grilla aparezca desde 700 px.
// Mobile (teléfono real) no entra en el nivel 2, que corre en Chromium (D19).

const WIDTHS = [320, 400, 599, 600, 700, 1000, 1023, 1024, 1600, 1920];

/** Cajas de las tarjetas que caen en la ventana (en el navegador, así leen el tamaño real). */
async function onScreenBoxes(page: Page, locator: Locator) {
  const height = page.viewportSize()?.height ?? 0;
  return locator.evaluateAll(
    (els, viewportHeight) =>
      els
        .map((e) => e.getBoundingClientRect())
        .filter((r) => r.bottom > 0 && r.top < viewportHeight)
        .map((r) => ({ left: r.left, right: r.right, top: r.top })),
    height,
  );
}

/** Ninguna tarjeta visible sale de la ventana a izquierda ni a derecha. */
async function expectCardsInsideWidth(page: Page, width: number): Promise<void> {
  const boxes = await onScreenBoxes(page, cards(page));
  expect(boxes.length, `tarjetas visibles a ${width} px`).toBeGreaterThan(0);
  for (const box of boxes) {
    expect(box.left, `tarjeta cortada a la izquierda a ${width} px`).toBeGreaterThanOrEqual(0);
    expect(box.right, `tarjeta cortada a la derecha a ${width} px`).toBeLessThanOrEqual(width);
  }
}

/** Columnas: tarjetas que comparten la fila más alta de la ventana. */
async function visibleColumns(page: Page, locator: Locator): Promise<number> {
  const boxes = await onScreenBoxes(page, locator);
  if (boxes.length === 0) return 0;
  const firstRow = Math.min(...boxes.map((b) => b.top));
  return boxes.filter((b) => Math.abs(b.top - firstRow) < 1).length;
}

test.describe('CU-007 · Responsive', () => {
  test('en todos los anchos de 320 a 1920 px, ninguna tarjeta se corta', async ({ page }) => {
    await openList(page);
    for (const width of WIDTHS) {
      await page.setViewportSize({ width, height: 800 });
      await expect.poll(() => cardsFitViewport(page)).toBe(true);
      await expectCardsInsideWidth(page, width);
    }
  });

  test('a 400 px el listado es de una sola columna', async ({ page }) => {
    await page.setViewportSize({ width: 400, height: 800 });
    await openList(page);
    expect(await visibleColumns(page, cards(page))).toBe(1);
  });

  test('a 700, 1000 y 1600 px el listado es una grilla de varias columnas, centrada a 1200 px como máximo', async ({
    page,
  }) => {
    await openList(page);
    for (const width of [700, 1000, 1600]) {
      await page.setViewportSize({ width, height: 800 });
      await expect
        .poll(() => visibleColumns(page, cards(page)), { message: `columnas a ${width} px` })
        .toBeGreaterThan(1);
    }
    await page.setViewportSize({ width: 1600, height: 800 });
    await expect
      .poll(async () => (await cardOf(page, 'Bulbasaur', 1).boundingBox())?.width ?? Infinity)
      .toBeLessThanOrEqual(1200);
  });

  test('el detalle se ve entero en 400 px y en 1000 px', async ({ page }) => {
    for (const width of [400, 1000]) {
      await page.setViewportSize({ width, height: 800 });
      await page.goto('/#/pokemon/25');
      await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
      // Tras cambiar el ancho, el layout se reacomoda: se espera a que la caja del nombre quede entera.
      await expect
        .poll(async () => {
          const name = await page.getByText('Pikachu', { exact: true }).first().boundingBox();
          return name !== null && name.x >= 0 && name.x + name.width <= width;
        }, { message: `nombre cortado a ${width} px`, timeout: 5_000 })
        .toBe(true);
    }
  });

  test('achicar la ventana con el detalle abierto mantiene el Pokémon', async ({ page }) => {
    await page.setViewportSize({ width: 1000, height: 800 });
    await page.goto('/#/pokemon/25');
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });

    await page.setViewportSize({ width: 400, height: 800 });
    await expect(page.getByText('#025').first()).toBeVisible();
    await expect(page.getByText('Pikachu', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('0,4 m').first()).toBeVisible();
  });

  test('la lista conserva sus tarjetas al achicar la ventana', async ({ page }) => {
    await page.setViewportSize({ width: 1000, height: 800 });
    await openList(page);
    const before = await cardNumbers(page);
    await page.setViewportSize({ width: 400, height: 800 });
    await expect.poll(() => cardsFitViewport(page)).toBe(true);
    const after = await cardNumbers(page);
    expect(after.filter((n) => before.includes(n)).length).toBeGreaterThan(0);
  });
});
