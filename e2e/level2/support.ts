import { expect, type BrowserContext, type Locator, type Page } from '@playwright/test';

// Ayudas compartidas por los specs de nivel 2. Flutter web pinta en canvas y, con
// `--dart-define=E2E=true`, expone un árbol de semántica (`flt-semantics`). Las
// tarjetas tienen la etiqueta "{nombre}, número {n}" (pokemonSemanticLabel) y su
// texto está en el DOM, así que se buscan por rol y nombre.

const CARD_NUMBER = /, número (\d+)$/;

/** Todas las tarjetas que hay en el árbol semántico ahora (visibles o en el caché de scroll). */
export function cards(page: Page): Locator {
  return page.getByRole('button', { name: /, número \d+$/ });
}

/** Tarjeta de un Pokémon por nombre y número, con el texto exacto de la etiqueta. */
export function cardOf(page: Page, name: string, number: number): Locator {
  return page.getByRole('button', { name: `${name}, número ${number}`, exact: true });
}

/** Números de las tarjetas del árbol semántico, en el orden en que aparecen. */
export async function cardNumbers(page: Page): Promise<number[]> {
  const labels = await cards(page).allTextContents();
  return labels
    .map((label) => CARD_NUMBER.exec(label)?.[1])
    .filter((raw): raw is string => raw !== undefined)
    .map(Number);
}

/** Abre el listado con red y espera la primera tarjeta (Bulbasaur, #001). */
export async function openList(page: Page): Promise<void> {
  await page.goto('/');
  await expect(cardOf(page, 'Bulbasaur', 1)).toBeVisible({ timeout: 15_000 });
}

/**
 * Desplaza el listado con la rueda, con el puntero sobre el centro de la ventana, y espera a que
 * cambie el conjunto de tarjetas visibles. Al llegar al final no cambia nada: el tiempo de espera
 * acota ese caso y no es un error.
 */
export async function scrollList(page: Page, dy = 500): Promise<void> {
  const viewport = page.viewportSize();
  if (!viewport) throw new Error('la ventana no tiene tamaño');
  const before = (await cardNumbers(page)).join(',');
  await page.mouse.move(viewport.width / 2, viewport.height / 2);
  await page.mouse.wheel(0, dy);
  await expect
    .poll(async () => (await cardNumbers(page)).join(','), { timeout: 500, intervals: [25, 50, 100] })
    .not.toBe(before)
    .catch(() => undefined);
}

/** Si el elemento cruza la ventana actual (no solo existe en el árbol semántico). */
export async function intersectsViewport(page: Page, locator: Locator): Promise<boolean> {
  // Flutter quita del árbol semántico lo que queda lejos de la ventana: no existe, no está en pantalla.
  if ((await locator.count()) === 0) return false;
  const box = await locator.boundingBox();
  const viewport = page.viewportSize();
  if (!box || !viewport) return false;
  return box.y < viewport.height && box.y + box.height > 0;
}

/**
 * Una tarjeta entera en la ventana: su caja no está recortada por el borde del listado
 * (Flutter recorta la caja semántica; una tarjeta recortada mide menos que la altura de reposo).
 */
async function cardFullyInViewport(page: Page, card: Locator): Promise<boolean> {
  if ((await card.count()) === 0) return false;
  const box = await card.boundingBox();
  const viewport = page.viewportSize();
  if (!box || !viewport) return false;
  const restingHeight = Math.max(
    ...(await cards(page).evaluateAll((els) => els.map((e) => e.getBoundingClientRect().height))),
  );
  return box.height >= restingHeight && box.y >= 0 && box.y + box.height <= viewport.height;
}

/**
 * Desplaza con la rueda hasta que una tarjeta entre entera en la ventana
 * (hacia abajo, o hacia arriba con dy < 0), para poder tocarla en su centro.
 */
export async function scrollUntilOnScreen(
  page: Page,
  card: Locator,
  maxSteps = 80,
  dy = 400,
): Promise<void> {
  for (let step = 0; step < maxSteps; step++) {
    if (await cardFullyInViewport(page, card)) return;
    await scrollList(page, dy);
  }
  throw new Error(`la tarjeta no apareció entera en el listado tras ${maxSteps} desplazamientos`);
}

/** Desplaza hasta que un texto (aviso, fin de lista) cruce la ventana. */
export async function scrollUntilTextVisible(
  page: Page,
  text: Locator,
  maxSteps = 80,
  dy = 400,
): Promise<void> {
  for (let step = 0; step < maxSteps; step++) {
    if (await intersectsViewport(page, text)) return;
    await scrollList(page, dy);
  }
  throw new Error(`el texto no apareció en el listado tras ${maxSteps} desplazamientos`);
}

/**
 * Recorre el listado de arriba abajo y devuelve los números visibles en cada paso.
 * El paso (500 px) es menor que la ventana (720 px), así que no se salta ninguna tarjeta.
 */
export async function walkList(
  page: Page,
  done: (snapshots: number[][]) => boolean,
  maxSteps = 400,
): Promise<number[][]> {
  const snapshots: number[][] = [];
  for (let step = 0; step < maxSteps; step++) {
    snapshots.push(await cardNumbers(page));
    if (done(snapshots)) break;
    await scrollList(page, 500);
  }
  return snapshots;
}

/** Números distintos de todas las tarjetas, en orden de primera aparición. */
export function distinctInOrder(snapshots: number[][]): number[] {
  const seen = new Set<number>();
  const ordered: number[] = [];
  for (const snapshot of snapshots) {
    for (const n of [...snapshot].sort((a, b) => a - b)) {
      if (!seen.has(n)) {
        seen.add(n);
        ordered.push(n);
      }
    }
  }
  return ordered;
}

/** URLs que el contexto pide a un host; sirve para contar consultas (red real, no caché del navegador). */
export function trackRequests(context: BrowserContext, hostname: string): string[] {
  const urls: string[] = [];
  context.on('request', (request) => {
    if (new URL(request.url()).hostname === hostname) urls.push(request.url());
  });
  return urls;
}

/** URLs que el contexto pide a la PokéAPI. */
export function trackPokeApi(context: BrowserContext): string[] {
  return trackRequests(context, 'pokeapi.co');
}

/** Espera a que el service worker de la build controle la página (necesario para recargar sin red). */
export async function waitForServiceWorker(page: Page): Promise<void> {
  await page.reload();
  await page.waitForFunction(() => navigator.serviceWorker?.controller !== null, undefined, {
    timeout: 20_000,
  });
}

/** Verdadero si todas las tarjetas visibles caben en el ancho actual de la ventana. */
export async function cardsFitViewport(page: Page): Promise<boolean> {
  const width = page.viewportSize()?.width ?? 0;
  const boxes = await cards(page).evaluateAll((els) =>
    els
      .map((e) => e.getBoundingClientRect())
      .filter((r) => r.bottom > 0 && r.top < window.innerHeight)
      .map((r) => ({ left: r.left, right: r.right })),
  );
  return boxes.length > 0 && boxes.every((b) => b.left >= 0 && b.right <= width);
}

/** Verifica el detalle de Pikachu (#025): los datos que pide CU-003 y CU-005. */
export async function expectPikachuDetail(page: Page): Promise<void> {
  await expect(page.getByText('#025').first()).toBeVisible({ timeout: 15_000 });
  await expect(page.getByText('Pikachu').first()).toBeVisible();
  await expect(page.getByText('Eléctrico').first()).toBeVisible();
  await expect(page.getByText('0,4 m').first()).toBeVisible();
  await expect(page.getByText('6,0 kg').first()).toBeVisible();
  for (const stat of ['PS', 'Ataque', 'Defensa', 'Ataque Especial', 'Defensa Especial', 'Velocidad']) {
    await expect(page.getByText(stat, { exact: true }).first()).toBeVisible();
  }
  await expect(page.getByText('Habilidades').first()).toBeVisible();
}
