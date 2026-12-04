import { test, expect, type Locator, type Page } from '@playwright/test';
import { cardNumbers, cards, cardOf, distinctInOrder, openList, walkList } from './support';

// CU-008 · Landscape (casos/CU-008.md).
// En horizontal, la grilla con más columnas y el detalle con la imagen al costado ya están en base.
// Además se verifica que la lista conserva su posición y sus Pokémon al rotar, y que nada se corta.
// Rotar se emula cambiando el tamaño de la ventana.

const PORTRAIT = { width: 390, height: 844 };
const LANDSCAPE = { width: 844, height: 390 };

/** Columnas: tarjetas que comparten la fila más alta de la ventana. */
async function visibleColumns(page: Page, locator: Locator): Promise<number> {
  const height = page.viewportSize()?.height ?? 0;
  const tops = await locator.evaluateAll(
    (els, viewportHeight) =>
      els
        .map((e) => e.getBoundingClientRect())
        .filter((r) => r.bottom > 0 && r.top < viewportHeight)
        .map((r) => r.top),
    height,
  );
  if (tops.length === 0) return 0;
  const firstRow = Math.min(...tops);
  return tops.filter((top) => Math.abs(top - firstRow) < 1).length;
}

test.describe('CU-008 · Landscape', () => {
  test('al rotar el listado, mantiene su posición y sus Pokémon', async ({ page }) => {
    await page.setViewportSize(PORTRAIT);
    await openList(page);
    await walkList(page, (seen) => distinctInOrder(seen).includes(30));
    const before = await cardNumbers(page);

    await page.setViewportSize(LANDSCAPE);
    await expect.poll(() => visibleColumns(page, cards(page))).toBeGreaterThan(1);

    const after = await cardNumbers(page);
    const kept = after.filter((n) => before.includes(n));
    expect(kept.length, 'ningún Pokémon visible antes sigue en pantalla tras rotar').toBeGreaterThan(0);
    expect(new Set(after).size, 'tarjetas repetidas tras rotar').toBe(after.length);
  });

  test('rotar muy rápido varias veces termina en horizontal, sin tarjetas duplicadas', async ({ page }) => {
    await page.setViewportSize(PORTRAIT);
    await openList(page);

    for (let turn = 0; turn < 6; turn++) {
      await page.setViewportSize(turn % 2 === 0 ? LANDSCAPE : PORTRAIT);
    }
    await page.setViewportSize(LANDSCAPE);
    await expect.poll(() => visibleColumns(page, cards(page))).toBeGreaterThan(1);

    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible();
    const numbers = await cardNumbers(page);
    expect(new Set(numbers).size, 'tarjetas repetidas tras girar varias veces').toBe(numbers.length);
  });

  test('en horizontal el detalle de Pikachu entra en la ventana', async ({ page }) => {
    await page.setViewportSize(LANDSCAPE);
    await page.goto('/#/pokemon/25');
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });

    const name = await page.getByText('Pikachu', { exact: true }).first().boundingBox();
    expect((name?.x ?? -1) >= 0 && (name?.x ?? 0) + (name?.width ?? 0) <= LANDSCAPE.width).toBe(true);
  });

  test('en horizontal el listado muestra más columnas que en vertical', async ({ page }) => {
    await page.setViewportSize(PORTRAIT);
    await openList(page);
    const vertical = await visibleColumns(page, cards(page));
    await page.setViewportSize(LANDSCAPE);
    await expect.poll(() => visibleColumns(page, cards(page))).toBeGreaterThan(vertical);
  });

  test('en horizontal el detalle pone la imagen al costado del contenido', async ({ page }) => {
    await page.setViewportSize(LANDSCAPE);
    await page.goto('/#/pokemon/25');
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
    const image = await page.getByRole('img', { name: /Pikachu/ }).first().boundingBox();
    const facts = await page.getByText('0,4 m').first().boundingBox();
    expect(image && facts && image.x + image.width <= facts.x).toBe(true);
  });
});
