import { test, expect } from '@playwright/test';
import {
  distinctInOrder,
  openList,
  scrollUntilTextVisible,
  trackPokeApi,
  walkList,
} from './support';

// CU-002 · Scroll infinito sin páginas duplicadas (casos/CU-002.md).
// Recorre el catálogo completo: 1025 tarjetas, 35 páginas de 30.

const POKEDEX_SIZE = 1025;
const PAGE_COUNT = Math.ceil(POKEDEX_SIZE / 30);
const ALL_NUMBERS = Array.from({ length: POKEDEX_SIZE }, (_, i) => i + 1);

test.describe('CU-002 · Scroll infinito', () => {
  test.setTimeout(300_000);

  test('recorrer todo el catálogo: #001 a #1025, sin repetidos ni faltantes, con fin de lista', async ({
    page,
  }) => {
    await openList(page);

    const snapshots = await walkList(page, (seen) => distinctInOrder(seen).includes(POKEDEX_SIZE), 800);

    for (const snapshot of snapshots) {
      expect(new Set(snapshot).size, 'tarjetas repetidas en una misma vista').toBe(snapshot.length);
    }
    expect(distinctInOrder(snapshots)).toEqual(ALL_NUMBERS);

    const end = page.getByText('Llegaste al final de la Pokédex');
    await scrollUntilTextVisible(page, end, 20);
    await expect(end).toBeVisible();
  });

  test('cada página se pide una sola vez (sin consultas duplicadas)', async ({ page }) => {
    const requests = trackPokeApi(page.context());
    await openList(page);
    await walkList(page, (seen) => distinctInOrder(seen).includes(POKEDEX_SIZE), 800);

    const listOffsets = requests
      .map((url) => new URL(url))
      .filter((url) => url.pathname.endsWith('/pokemon'))
      .map((url) => url.searchParams.get('offset'));
    expect(new Set(listOffsets).size, 'offsets pedidos más de una vez').toBe(listOffsets.length);
    expect(listOffsets).toHaveLength(PAGE_COUNT);
  });

  test('si se corta la red a mitad de la paginación, el pie ofrece reintentar y lo visto sigue', async ({
    page,
    context,
  }) => {
    // NOTA (desvío): el texto del pie ("Sin conexión: no se pueden cargar más") está dentro de un
    // Row con Expanded y Flutter no lo expone en el árbol semántico de la build E2E. Se asserta
    // el botón "Reintentar" del pie y las tarjetas que ya estaban cargadas; el texto se verifica a mano.
    await openList(page);
    await context.route('https://pokeapi.co/**', (route) => route.abort());

    await walkList(page, () => false, 60);

    await expect(page.getByRole('button', { name: 'Reintentar' }).first()).toBeVisible();
    await expect(page.getByRole('button', { name: /, número \d+$/ }).first()).toBeAttached();
  });
});
