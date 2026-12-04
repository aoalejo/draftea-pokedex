import { test, expect, type Route } from '@playwright/test';
import { cardNumbers, cards, distinctInOrder, openList, trackRequests, walkList } from './support';

// CU-009 · Imagen que falla muestra fallback (casos/CU-009.md).
// Las imágenes salen de raw.githubusercontent.com. Se cortan con route.abort() (FR-008).
// Lo que se mide es el tamaño de las tarjetas y que el listado siga: el placeholder en sí no
// tiene semántica, así que su aspecto se revisa a mano.

const IMAGE_HOST = 'https://raw.githubusercontent.com/**';

test.describe('CU-009 · Imagen que falla', () => {
  test('con las imágenes cortadas, las tarjetas no cambian de alto y el listado sigue', async ({
    page,
    context,
  }) => {
    const aborted: string[] = [];
    await context.route(IMAGE_HOST, (route: Route) => {
      aborted.push(route.request().url());
      return route.abort();
    });
    await openList(page);

    // Las tarjetas recortadas por el borde del listado miden menos: la altura de reposo es la mayor,
    // y tiene que repetirse en varias tarjetas enteras aunque la imagen no cargue.
    const heights = await cards(page).evaluateAll((els) =>
      els.map((e) => Math.round(e.getBoundingClientRect().height)),
    );
    const resting = Math.max(...heights);
    expect(heights.filter((h) => h === resting).length, 'tarjetas enteras con la altura de reposo').toBeGreaterThanOrEqual(3);

    const snapshots = await walkList(page, (seen) => distinctInOrder(seen).includes(40));
    expect(distinctInOrder(snapshots).slice(0, 40)).toEqual(Array.from({ length: 40 }, (_, i) => i + 1));
    expect(await cardNumbers(page)).not.toHaveLength(0);
    expect(aborted.length, 'ninguna imagen se pidió: la prueba no cortó nada').toBeGreaterThan(0);
  });

  test('con la imagen del detalle cortada, el detalle conserva sus datos', async ({ page, context }) => {
    const aborted = trackRequests(context, 'raw.githubusercontent.com');
    await context.route(IMAGE_HOST, (route: Route) => route.abort());
    await page.goto('/#/pokemon/25');

    await expect(page.getByText('0,4 m').first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByText('6,0 kg').first()).toBeVisible();
    await expect(page.getByText('Velocidad', { exact: true }).first()).toBeVisible();
    await expect(page.getByText('Pikachu', { exact: true }).first()).toBeVisible();
    expect(aborted.length, 'ninguna imagen se pidió: la prueba no cortó nada').toBeGreaterThan(0);
  });
});
