import { test, expect, type Browser, type BrowserContext, type Page, type Route } from '@playwright/test';
import { mkdirSync, writeFileSync } from 'node:fs';
import { cardNumbers, cardOf, cards, openList, scrollList, trackPokeApi, waitForServiceWorker } from '../level2/support';

// Mediciones de los criterios de éxito en web (T060, parte web). No corre con `npm test`:
// `npm run measure` (proyecto "measure" de playwright.config.ts). Imprime una tabla y deja las filas en
// `measure/results.json`; los resultados se redactan en docs/MEASUREMENTS.md.
// Red real (pokeapi.co y raw.githubusercontent.com), Chrome headless, build release con E2E=true.

const RUNS = 5;
const DATA_HOST = 'https://pokeapi.co/**';
const SPRITE_HOST = 'raw.githubusercontent.com';
const PIKACHU_FACT = '0,4 m';

const rows: { criterio: string; resultado: string; pasa: boolean }[] = [];

/** Anota una fila de la tabla y falla (sin cortar la corrida) si no pasa. */
function record(criterio: string, resultado: string, pasa: boolean): void {
  rows.push({ criterio, resultado, pasa });
  expect.soft(pasa, `${criterio}: ${resultado}`).toBe(true);
}

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}

const ms = (value: number): string => `${Math.round(value)} ms`;
const kb = (bytes: number): string => `${(bytes / 1024).toFixed(1)} KB`;
const spriteId = (url: string): number | null => Number(/\/sprites\/pokemon\/(\d+)\.png$/.exec(url)?.[1]) || null;
const padded = (id: number): string => `#${String(id).padStart(3, '0')}`;

test.describe.configure({ mode: 'serial' });
test.setTimeout(120_000);

test.afterAll(() => {
  console.log(
    ['', '| Criterio | Resultado | Pasa |', '|---|---|---|']
      .concat(rows.map((r) => `| ${r.criterio} | ${r.resultado} | ${r.pasa ? 'sí' : 'NO'} |`))
      .join('\n'),
  );
  mkdirSync('measure', { recursive: true });
  writeFileSync('measure/results.json', JSON.stringify(rows, null, 2));
});

/**
 * Tiempo hasta ver la primera página completa: Bulbasaur en pantalla y todos los sprites de las
 * tarjetas visibles ya bajados. Contexto nuevo, así que IndexedDB está vacío y los datos salen de la red.
 * Con `appStarted` la app arranca en un id inexistente (no pide el listado) y se cuenta desde "Ir al listado".
 */
async function firstPageTime(browser: Browser, appStarted: boolean): Promise<number> {
  const context = await browser.newContext({ locale: 'es-AR' });
  const finished = new Set<number>();
  context.on('requestfinished', (request) => {
    const id = new URL(request.url()).hostname === SPRITE_HOST ? spriteId(request.url()) : null;
    if (id !== null) finished.add(id);
  });
  const page = await context.newPage();
  const goToList = page.getByRole('button', { name: 'Ir al listado' });
  await page.goto(appStarted ? '/#/pokemon/99999' : '/', { waitUntil: 'commit' });
  if (appStarted) await goToList.waitFor({ timeout: 15_000 });
  const start = performance.now();
  if (appStarted) await goToList.click();
  await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 20_000 });
  await expect
    .poll(async () => (await cardNumbers(page)).every((n) => finished.has(n)), { timeout: 20_000, intervals: [10, 20, 50] })
    .toBe(true);
  const elapsed = performance.now() - start;
  await context.close();
  return elapsed;
}

test('SC-001: primera página completa', async ({ browser }) => {
  const started: number[] = [];
  const fromNavigation: number[] = [];
  for (let run = 0; run < RUNS; run++) {
    started.push(await firstPageTime(browser, true));
    fromNavigation.push(await firstPageTime(browser, false));
  }
  record(
    'SC-001',
    `${ms(median(started))} con la app iniciada (mediana de ${RUNS}); ${ms(median(fromNavigation))} desde la navegación, con el arranque de Flutter incluido`,
    median(started) < 2_000,
  );
});

/** Una primera página sola: consultas de datos y bytes de cuerpo y con cabeceras de la consulta y los 30 sprites. */
async function firstPageBytes(browser: Browser, viewport: { width: number; height: number }) {
  const context = await browser.newContext({ locale: 'es-AR', viewport });
  const queries: string[] = [];
  const bytes = { data: { body: 0, total: 0 }, sprites: new Map<number, { body: number; total: number }>() };
  const pending: Promise<void>[] = [];
  context.on('requestfinished', (request) => {
    const url = new URL(request.url());
    if (url.hostname !== 'pokeapi.co' && url.hostname !== SPRITE_HOST) return;
    pending.push(
      request.sizes().then((s) => {
        const size = { body: s.responseBodySize, total: s.requestHeadersSize + s.responseHeadersSize + s.responseBodySize };
        if (url.hostname === 'pokeapi.co') {
          queries.push(request.url());
          if (url.searchParams.get('offset') === '0') bytes.data = size;
        } else bytes.sprites.set(spriteId(request.url()) ?? 0, size);
      }),
    );
  });
  const page = await context.newPage();
  await openList(page);
  await page.waitForLoadState('networkidle');
  await Promise.all(pending);
  // Los sprites de la primera página que la ventana no pidió se bajan aparte, para sumar siempre los 30.
  for (let id = 1; id <= 30; id++) {
    if (bytes.sprites.has(id)) continue;
    const response = await context.request.get(`https://${SPRITE_HOST}/PokeAPI/sprites/master/sprites/pokemon/${id}.png`);
    const body = (await response.body()).length;
    bytes.sprites.set(id, { body, total: body });
  }
  await context.close();
  const first30 = [...bytes.sprites.entries()].filter(([id]) => id <= 30).map(([, size]) => size);
  const sum = (key: 'body' | 'total'): number => bytes.data[key] + first30.reduce((acc, s) => acc + s[key], 0);
  return { queries: queries.length, dataBody: bytes.data.body, body: sum('body'), total: sum('total') };
}

test('SC-002: bytes y consultas de la primera página', async ({ browser }) => {
  // Teléfono: entra una sola página. Escritorio: la grilla muestra más de 30 tarjetas y pide la segunda.
  const phone = await firstPageBytes(browser, { width: 390, height: 844 });
  const desktop = await firstPageBytes(browser, { width: 1280, height: 720 });
  record(
    'SC-002',
    `teléfono (390 px): ${phone.queries} consulta de datos de ${kb(phone.dataBody)} más 30 sprites = ${kb(phone.body)} de cuerpo (${kb(phone.total)} con cabeceras HTTP); escritorio (1280 px): ${desktop.queries} consultas, porque la ventana alcanza a pedir la segunda página`,
    phone.body < 50 * 1024 && phone.queries === 1,
  );
});

test('SC-003: lo ya visto, dentro de la vigencia, no consulta la API', async ({ page }) => {
  const requests = trackPokeApi(page.context());
  await openList(page);
  await page.goto('/#/pokemon/25');
  await expect(page.getByText(PIKACHU_FACT).first()).toBeVisible({ timeout: 15_000 });
  await page.waitForLoadState('networkidle');

  const reopen = async (path: string, visible: () => Promise<void>): Promise<number> => {
    const mark = requests.length;
    await page.goto(path);
    await page.reload();
    await visible();
    await page.waitForLoadState('networkidle');
    return requests.length - mark;
  };
  const list = await reopen('/', () => expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 }));
  const detail = await reopen('/#/pokemon/25', () =>
    expect(page.getByText(PIKACHU_FACT).first()).toBeVisible({ timeout: 15_000 }),
  );
  record(
    'SC-003',
    `${list} consultas a pokeapi.co al reabrir el listado y ${detail} al reabrir el detalle de Pikachu (recarga completa, dentro de las 24 h)`,
    list === 0 && detail === 0,
  );
});

test('SC-004 (web): sin red, listado y detalle vistos', async ({ page, context }) => {
  await openList(page);
  await waitForServiceWorker(page);
  await page.goto('/#/pokemon/25');
  await expect(page.getByText(PIKACHU_FACT).first()).toBeVisible({ timeout: 15_000 });
  await page.close();
  await context.setOffline(true);

  /** Abre la ruta en una pestaña nueva (recarga completa) y mide hasta ver lo esperado. */
  const timeOffline = async (path: string, visible: (p: Page) => Promise<void>): Promise<number> => {
    const tab = await context.newPage();
    const start = performance.now();
    await tab.goto(path);
    await visible(tab);
    const elapsed = performance.now() - start;
    await tab.close();
    return elapsed;
  };
  const list: number[] = [];
  const detail: number[] = [];
  for (let run = 0; run < RUNS; run++) {
    list.push(await timeOffline('/', (p) => expect(cardOf(p, 'Bulbasaur', 1)).toBeVisible({ timeout: 10_000 })));
    detail.push(
      await timeOffline('/#/pokemon/25', (p) => expect(p.getByText(PIKACHU_FACT).first()).toBeVisible({ timeout: 10_000 })),
    );
  }
  record(
    'SC-004 (web)',
    `listado ${ms(median(list))} y detalle #25 ${ms(median(detail))} tras recargar sin red (mediana de ${RUNS}, incluye arrancar Flutter)`,
    median(list) < 1_000 && median(detail) < 1_000,
  );
});

test('SC-005: catálogo completo, 1025 únicos', async ({ page }) => {
  test.setTimeout(900_000);
  await openList(page);
  const seen = new Set<number>();
  let repeatedInView = 0;
  let steps = 0;
  let lastNew = 0;
  const started = performance.now();
  while (seen.size < 1025 && steps - lastNew <= 120) {
    const visible = await cardNumbers(page);
    if (new Set(visible).size !== visible.length) repeatedInView++;
    const before = seen.size;
    visible.forEach((n) => seen.add(n));
    if (seen.size > before) lastNew = steps;
    await scrollList(page, 600);
    steps++;
  }
  const missing = Array.from({ length: 1025 }, (_, i) => i + 1).filter((n) => !seen.has(n)).length;
  const outOfRange = [...seen].filter((n) => n < 1 || n > 1025).length;
  record(
    'SC-005',
    `${seen.size} números únicos (faltan ${missing}, fuera de rango ${outOfRange}, repetidos a la vista ${repeatedInView}) en ${steps} desplazamientos y ${Math.round((performance.now() - started) / 1000)} s`,
    seen.size === 1025 && missing === 0 && outOfRange === 0 && repeatedInView === 0,
  );
});

/** Normaliza un nombre para compararlo con el texto de la pantalla ("mr-mime" ~ "Mr. Mime"). */
const squash = (text: string): string => text.toLowerCase().replace(/[^a-z0-9]/g, '');

test('SC-007: 20 links directos y el botón atrás', async ({ browser }) => {
  test.setTimeout(300_000);
  // Ids al azar con semilla fija, para repetir la corrida.
  let seed = 20261204;
  const ids = new Set<number>();
  while (ids.size < 20) {
    seed = (seed * 1664525 + 1013904223) % 4294967296;
    ids.add(1 + Math.floor((seed / 4294967296) * 1025));
  }
  const setup = await browser.newContext({ locale: 'es-AR' });
  const listing = await setup.request.get('https://pokeapi.co/api/v2/pokemon?limit=1025');
  const names = new Map(
    ((await listing.json()) as { results: { name: string; url: string }[] }).results.map((r) => [
      Number(/\/(\d+)\/$/.exec(r.url)?.[1]),
      r.name,
    ]),
  );
  await setup.close();

  const wrong: string[] = [];
  for (const id of ids) {
    const context = await browser.newContext({ locale: 'es-AR' });
    const page = await context.newPage();
    await page.goto(`/#/pokemon/${id}`);
    try {
      await expect(page.getByText(padded(id)).first()).toBeVisible({ timeout: 15_000 });
      await expect
        .poll(async () => squash(await page.locator('body').innerText()).includes(squash(names.get(id) ?? '?')), { timeout: 10_000 })
        .toBe(true);
    } catch {
      wrong.push(`#${id} ${names.get(id)}`);
    }
    await context.close();
  }

  // Atrás: listado, link directo en la misma pestaña, atrás.
  const page = await (await browser.newContext({ locale: 'es-AR' })).newPage();
  await openList(page);
  const backWrong: number[] = [];
  for (const id of [...ids].slice(0, 5)) {
    await page.goto(`/#/pokemon/${id}`);
    await expect(page.getByText(padded(id)).first()).toBeVisible({ timeout: 15_000 });
    await page.goBack();
    await expect(cards(page).first())
      .toBeVisible({ timeout: 10_000 })
      .catch(() => backWrong.push(id));
  }
  record(
    'SC-007',
    `${ids.size - wrong.length}/${ids.size} links directos abren el Pokémon correcto${wrong.length ? ` (fallan ${wrong.join(', ')})` : ''}; atrás vuelve al listado en ${5 - backWrong.length}/5`,
    wrong.length === 0 && backWrong.length === 0,
  );
});

/** Reemplaza cada valor guardado en las cajas de Hive (IndexedDB) por JSON roto. Devuelve cuántos. */
async function corruptCache(context: BrowserContext): Promise<number> {
  const page = await context.newPage();
  await page.goto('/manifest.json');
  const corrupted = await page.evaluate(async () => {
    let count = 0;
    for (const name of ['pokedex_pages_v1', 'pokedex_details_v1']) {
      await new Promise<void>((resolve, reject) => {
        const open = indexedDB.open(name);
        open.onerror = () => reject(open.error);
        open.onsuccess = () => {
          const db = open.result;
          const store = db.objectStoreNames[0];
          if (!store) return resolve();
          const tx = db.transaction(store, 'readwrite');
          const cursor = tx.objectStore(store).openCursor();
          cursor.onsuccess = () => {
            const c = cursor.result;
            if (!c) return;
            c.update('{"esto no es un json');
            count++;
            c.continue();
          };
          tx.oncomplete = () => (db.close(), resolve());
          tx.onerror = () => reject(tx.error);
        };
      });
    }
    return count;
  });
  await page.close();
  return corrupted;
}

test('SC-008: fallos con mensaje y salida', async ({ browser }) => {
  test.setTimeout(240_000);
  const outcomes: string[] = [];
  /** Corre un caso en un contexto nuevo; anota "ok" o la falla. */
  const scenario = async (caso: string, run: (context: BrowserContext) => Promise<void>): Promise<void> => {
    const context = await browser.newContext({ locale: 'es-AR' });
    try {
      await run(context);
      outcomes.push(`${caso}: ok`);
    } catch (error) {
      outcomes.push(`${caso}: FALLA (${String(error).split('\n')[0]})`);
    }
    await context.close();
  };
  /** Hay un mensaje legible y una salida (botón); la pantalla no está en blanco. */
  const expectMessageAndExit = async (page: Page, message: string, exit: string): Promise<void> => {
    await expect(page.getByText(message).first()).toBeVisible({ timeout: 15_000 });
    await expect(page.getByRole('button', { name: exit }).first()).toBeVisible();
  };
  const cut = (context: BrowserContext, handler: (route: Route) => Promise<void>): Promise<void> =>
    context.route(DATA_HOST, handler);
  const abort = (route: Route): Promise<void> => route.abort();
  const serverError = (route: Route): Promise<void> => route.fulfill({ status: 500, body: 'error' });

  for (const [caso, handler, message] of [
    ['sin red y sin datos', abort, 'No hay conexión'],
    ['servicio caído (HTTP 500)', serverError, 'Algo salió mal'],
  ] as const) {
    for (const [pantalla, path] of [['listado', '/'], ['detalle', '/#/pokemon/25']]) {
      await scenario(`${caso}, ${pantalla}`, async (context) => {
        await cut(context, handler);
        const page = await context.newPage();
        await page.goto(path);
        await expectMessageAndExit(page, message, 'Reintentar');
      });
    }
  }
  await scenario('Pokémon inexistente (#99999)', async (context) => {
    const page = await context.newPage();
    await page.goto('/#/pokemon/99999');
    await expectMessageAndExit(page, 'Pokémon no encontrado', 'Ir al listado');
  });
  /** Guarda listado y detalle, cierra la app y rompe lo guardado. */
  const seedAndCorrupt = async (context: BrowserContext): Promise<void> => {
    const page = await context.newPage();
    await openList(page);
    await page.goto('/#/pokemon/25');
    await expect(page.getByText(PIKACHU_FACT).first()).toBeVisible({ timeout: 15_000 });
    await page.waitForLoadState('networkidle');
    await page.close();
    expect(await corruptCache(context), 'entradas corrompidas en IndexedDB').toBeGreaterThan(0);
  };
  await scenario('datos guardados dañados y sin red (listado y detalle)', async (context) => {
    await seedAndCorrupt(context);
    await cut(context, abort);
    const page = await context.newPage();
    await page.goto('/');
    await expectMessageAndExit(page, 'No hay conexión', 'Reintentar');
    await page.goto('/#/pokemon/25');
    await page.reload();
    await expectMessageAndExit(page, 'No hay conexión', 'Reintentar');
  });
  await scenario('datos guardados dañados y con red (se descartan y se vuelve a pedir)', async (context) => {
    await seedAndCorrupt(context);
    const page = await context.newPage();
    await page.goto('/');
    await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
  });

  record('SC-008', outcomes.join('; '), outcomes.every((o) => o.endsWith(': ok')));
});
