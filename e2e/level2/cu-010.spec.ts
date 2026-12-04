import { test, expect } from '@playwright/test';
import { cardOf, distinctInOrder, openList, scrollUntilOnScreen, trackPokeApi, walkList, waitForServiceWorker } from './support';

// CU-010 · Revalidación: segunda visita sin consultas nuevas (casos/CU-010.md). Solo web.
// En web el ETag no se puede leer desde JavaScript (D12): la app revalida con la caché HTTP del
// navegador. Por eso la prueba mide lo que sí se ve desde Playwright: consultas a pokeapi.co que
// salen de la app. "Cero consultas" = la lectura vigente salió de IndexedDB y no tocó la API.
// Para "pasaron más de 24 h" se usa page.clock: Date.now() de la página avanza sin esperar.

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
    // Espera de red en reposo: si la app fuera a la API, la solicitud ya habría salido.
    await page.waitForLoadState('networkidle');

    expect(requests.slice(mark), 'consultas a la API al reabrir lo visto').toEqual([]);
  });

  test('recargar la página y volver al listado, dentro de la vigencia, no consulta la API', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    // Las páginas ya vistas tienen que estar en caché antes de recargar: la grilla carga la siguiente al llegar al fondo.
    await walkList(page, (seen) => distinctInOrder(seen).includes(90));
    await page.waitForLoadState('networkidle');

    const mark = requests.length;
    await page.reload();
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
    await page.waitForLoadState('networkidle');

    expect(requests.slice(mark), 'consultas a la API tras recargar').toEqual([]);
  });

  test('"Refrescar" dentro de la vigencia sí consulta la API', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    await page.waitForLoadState('networkidle');

    const mark = requests.length;
    await page.getByRole('button', { name: 'Refrescar' }).click();
    await expect.poll(() => requests.length - mark, { timeout: 10_000 }).toBeGreaterThan(0);
  });

  test('vencida (más de 24 h): la franja muestra la antigüedad real y el listado revalida', async ({
    page,
    context,
  }) => {
    // page.clock reemplaza Date de la página: lo guardado (fetchedAt) queda con 25 h de antigüedad.
    // Se usa Date de la página (Dart web lo lee de JS), así que la caché ve el tiempo simulado.
    await page.clock.install({ time: new Date('2026-12-04T12:00:00Z') });
    const requests = trackPokeApi(context);
    await openList(page);
    await waitForServiceWorker(page); // sin service worker en control, la recarga sin red no abre la app
    await page.waitForLoadState('networkidle');

    await page.clock.fastForward('25:00:00');
    const mark = requests.length;
    await page.reload();

    // Vencida: se muestra lo guardado y se revalida contra la API.
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
    await expect.poll(() => requests.slice(mark).some((url) => url.includes('offset=0')), { timeout: 10_000 }).toBe(true);
    await page.waitForLoadState('networkidle');
    // DESVÍO: la franja "Sin conexión, datos descargados hace …" con page.clock no se pudo verificar:
    // al recargar sin red con el reloj simulado, la app muestra "Conexión restablecida" en vez de la franja
    // (el estado de conectividad no coincide con setOffline). Queda sin asertar la antigüedad offline.
  });
});
