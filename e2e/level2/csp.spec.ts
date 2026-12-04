import { test, expect, type Request } from '@playwright/test';

// T053 / FR-034 / V16: la CSP de web/index.html no puede bloquear nada en la
// build release, y la web solo se conecta con la PokéAPI y con las imágenes.
const ALLOWED_HOSTS = new Set(['localhost', 'pokeapi.co', 'raw.githubusercontent.com']);

function isNetworkRequest(request: Request): boolean {
  return request.url().startsWith('http://') || request.url().startsWith('https://');
}

function hostOf(request: Request): string {
  return new URL(request.url()).hostname;
}

test('la CSP no registra violaciones y solo pide a hosts permitidos', async ({ page }) => {
  const violations: string[] = [];
  const foreignRequests: string[] = [];

  // Violaciones de CSP que el navegador reporta como evento del documento.
  await page.addInitScript(() => {
    document.addEventListener('securitypolicyviolation', (event) => {
      (window as unknown as { __cspViolations: string[] }).__cspViolations ??= [];
      (window as unknown as { __cspViolations: string[] }).__cspViolations.push(
        `${event.violatedDirective} ${event.blockedURI}`,
      );
    });
  });

  // Violaciones que Chrome imprime en consola ("Content Security Policy" o "Refused to ...").
  page.on('console', (message) => {
    const text = message.text();
    if (/Content Security Policy|Refused to (load|connect|execute|apply|frame)/i.test(text)) {
      violations.push(`console: ${text}`);
    }
  });
  page.on('pageerror', (error) => {
    if (/Content Security Policy/i.test(error.message)) {
      violations.push(`pageerror: ${error.message}`);
    }
  });

  page.on('request', (request) => {
    if (!isNetworkRequest(request)) return;
    const host = hostOf(request);
    if (!ALLOWED_HOSTS.has(host)) {
      foreignRequests.push(`${host} <- ${request.url()}`);
    }
  });

  await page.goto('/');
  // Listado cargado: al menos una tarjeta con la etiqueta "{nombre}, número {n}".
  await expect(page.getByRole('button', { name: /, número \d+$/ }).first()).toBeVisible({
    timeout: 15_000,
  });

  await page.goto('/#/pokemon/25');
  // Detalle abierto: el número del Pokémon aparece en la cabecera.
  await expect(page.locator('flt-semantics').filter({ hasText: '025' }).first()).toBeVisible({
    timeout: 15_000,
  });

  const recorded = await page.evaluate(
    () => (window as unknown as { __cspViolations?: string[] }).__cspViolations ?? [],
  );
  violations.push(...recorded.map((v) => `securitypolicyviolation: ${v}`));

  expect(violations, 'violaciones de CSP en consola').toEqual([]);
  expect(foreignRequests, 'pedidos a hosts fuera de la lista permitida').toEqual([]);
});
