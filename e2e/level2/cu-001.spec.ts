import { test, expect } from '@playwright/test';
import {
  cardNumbers,
  cardOf,
  distinctInOrder,
  openList,
  trackRequests,
  walkList,
} from './support';

// CU-001 · Listado carga con imágenes y paginación (casos/CU-001.md).
// El esqueleto de carga no tiene semántica en Flutter web: se verifica a mano (V1).

const FIRST_PAGE = Array.from({ length: 30 }, (_, i) => i + 1);

test.describe('CU-001 · Listado con paginación', () => {
  test('la primera página son 30 tarjetas, de #001 a #030, en orden, con sus imágenes', async ({ page }) => {
    const images = trackRequests(page.context(), 'raw.githubusercontent.com');
    await openList(page);
    const snapshots = await walkList(page, (seen) => distinctInOrder(seen).length >= 30);

    expect(distinctInOrder(snapshots).slice(0, 30)).toEqual(FIRST_PAGE);
    // La imagen sale de la URL de la tarjeta (sin pedidos extra): sprites del listado.
    expect(images.some((url) => url.includes('/sprites/pokemon/'))).toBe(true);
  });

  // El tiempo de la primera página (SC-001) se mide en level2/timing.spec.ts, proyecto perf.

  test('recargar varias veces no cambia el orden', async ({ page }) => {
    await openList(page);
    for (let reload = 0; reload < 3; reload++) {
      await page.reload();
      await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
      const top = [...(await cardNumbers(page))].sort((a, b) => a - b).slice(0, 5);
      expect(top).toEqual([1, 2, 3, 4, 5]);
    }
  });

  test('girar la ventana durante la carga no duplica ni desordena', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('/');
    await page.setViewportSize({ width: 844, height: 390 });
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });

    const snapshots = await walkList(page, (seen) => distinctInOrder(seen).length >= 20);
    for (const snapshot of snapshots) {
      expect(new Set(snapshot).size, 'tarjetas repetidas en una misma vista').toBe(snapshot.length);
    }
    expect(distinctInOrder(snapshots).slice(0, 20)).toEqual(FIRST_PAGE.slice(0, 20));
  });
});
