import { test, expect } from '@playwright/test';
import { openList } from './support';

// "Refrescar" en web tiene que llegar a la red, no a la caché HTTP del navegador (D46).
// La PokéAPI responde `max-age=86400`: sin `Cache-Control: no-cache`, Chrome contesta el
// refresco desde su caché de disco y la API nunca se entera.
//
// Por eso este spec NO usa `page.route` ni `context.route`: interceptar la red apaga la caché
// del navegador y el bug no se ve (así se escapó en la entrega). Acá se mira el tráfico real con
// el protocolo de DevTools (CDP): `fromDiskCache` y `fromServiceWorker` dicen de dónde salió
// cada respuesta.

const LIST_PATH = 'pokeapi.co/api/v2/pokemon?offset=0';

interface ListResponse {
  fromDiskCache: boolean;
  fromServiceWorker: boolean;
}

test.describe('Refrescar en web llega a la red (D46)', () => {
  test('el refresco de la primera página sale a la red, no de la caché del navegador', async ({
    page,
    context,
  }) => {
    const cdp = await context.newCDPSession(page);
    await cdp.send('Network.enable');

    const listRequestIds = new Set<string>();
    const listResponses: ListResponse[] = [];

    cdp.on('Network.requestWillBeSent', (event: { requestId: string; request: { url: string } }) => {
      if (event.request.url.includes(LIST_PATH)) listRequestIds.add(event.requestId);
    });
    cdp.on(
      'Network.responseReceived',
      (event: { requestId: string; response: ListResponse }) => {
        if (!listRequestIds.has(event.requestId)) return;
        listResponses.push({
          fromDiskCache: event.response.fromDiskCache,
          fromServiceWorker: event.response.fromServiceWorker,
        });
      },
    );

    await openList(page);
    const mark = listResponses.length;

    await page.getByRole('button', { name: 'Refrescar' }).click();
    await expect
      .poll(() => listResponses.length, { timeout: 10_000, message: 'no llegó la respuesta del refresco' })
      .toBeGreaterThan(mark);

    const refresh = listResponses[listResponses.length - 1];
    expect(refresh.fromDiskCache, 'el refresco salió de la caché HTTP del navegador').toBe(false);
    expect(refresh.fromServiceWorker, 'el refresco salió del service worker').toBe(false);
  });
});
