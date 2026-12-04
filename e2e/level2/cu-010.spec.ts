import { test, expect } from '@playwright/test';
import { cardOf, distinctInOrder, openList, scrollUntilOnScreen, trackPokeApi, walkList } from './support';

// CU-010 · Revalidación: segunda visita sin consultas nuevas (casos/CU-010.md). Solo web.
// En web el ETag no se puede leer desde JavaScript (D12): la app revalida con la caché HTTP del
// navegador. Por eso la prueba mide lo que sí se ve desde Playwright: consultas a pokeapi.co que
// salen de la app. "Cero consultas" = la lectura vigente salió de IndexedDB y no tocó la API.

test.describe('CU-010 · Revalidación en web', () => {
  test.setTimeout(120_000);

  test('dentro de la vigencia, volver al listado y reabrir un detalle no consulta la API', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    await scrollUntilOnScreen(page, cardOf(page, 'Pikachu', 25));
    await cardOf(page, 'Pikachu', 25).click();
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });

    const mark = requests.length;
    await page.goBack();
    await expect(cardOf(page, 'Pikachu', 25)).toBeVisible();
    await scrollUntilOnScreen(page, cardOf(page, 'Pikachu', 25));
    await cardOf(page, 'Pikachu', 25).click();
    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
    await page.waitForTimeout(1_000);

    expect(requests.slice(mark), 'consultas a la API al reabrir lo visto').toEqual([]);
  });

  test('recargar la página y volver al listado, dentro de la vigencia, no consulta la API', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    // Las páginas ya vistas tienen que estar en caché antes de recargar: la grilla carga la siguiente al llegar al fondo.
    await walkList(page, (seen) => distinctInOrder(seen).includes(90));
    await page.waitForTimeout(500);

    const mark = requests.length;
    await page.reload();
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
    await page.waitForTimeout(1_000);

    expect(requests.slice(mark), 'consultas a la API tras recargar').toEqual([]);
  });

  test('"Refrescar" dentro de la vigencia sí consulta la API', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    await page.waitForTimeout(500);

    const mark = requests.length;
    await page.getByRole('button', { name: 'Refrescar' }).click();
    await expect.poll(() => requests.length - mark, { timeout: 10_000 }).toBeGreaterThan(0);
  });

  test.fixme('vencida (más de 24 h), la franja refleja la antigüedad real y el listado revalida sin reemplazar nada si la API devuelve lo mismo', async () => {
    // FIXME (desvío): simular fetchedAt vencido requiere editar el IndexedDB de Hive desde la página,
    // y el formato de cajas de Hive CE no está fijado en el harness. Pendiente.
  });
});
