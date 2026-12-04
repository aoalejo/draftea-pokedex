import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import type { BrowserContext, Page } from '@playwright/test';
import { appTarget } from './config';
import type { ToolCall } from './llm';

const MAX_TREE = 6000;

/** El contexto solo deja navegar (documentos) dentro del origen de la app; los recursos pasan. */
export async function guardNavigation(context: BrowserContext, appUrl: string) {
  await context.route('**/*', (route) => {
    const req = route.request();
    if (req.isNavigationRequest() && !appTarget(req.url(), appUrl)) return route.abort();
    return route.continue();
  });
}

/** Árbol de accesibilidad recortado para no inflar el contexto. */
export async function readTree(page: Page): Promise<string> {
  const tree = await page
    .locator('body')
    .ariaSnapshot()
    .catch((e) => `(sin árbol: ${e.message})`);
  return tree.length > MAX_TREE ? `${tree.slice(0, MAX_TREE)}\n…(recortado)` : tree;
}

export interface ToolEnv {
  page: Page;
  context: BrowserContext;
  shotsDir: string;
  caseId: string;
  appUrl: string;
}

/** Ejecuta una herramienta y devuelve una línea corta de resultado. */
export async function runTool(env: ToolEnv, call: ToolCall): Promise<string> {
  const { page, context } = env;
  const a = call.args;
  const label = String(a.label ?? '');
  switch (call.name) {
    case 'navigate': {
      const raw = String(a.url ?? '');
      const url = appTarget(raw, env.appUrl);
      if (!url) return `RECHAZADO: la app está en ${env.appUrl} y solo se navega dentro de ella (${raw})`;
      await page.goto(url, { waitUntil: 'load', timeout: 20_000 });
      return `abrió ${url}`;
    }
    case 'tap':
      // Los botones de Flutter web exponen su texto como nombre accesible (rol button).
      await page
        .getByRole('button', { name: label })
        .or(page.getByLabel(label))
        .first()
        .click({ timeout: 5000 });
      return `tocó "${label}"`;
    case 'type':
      await page.getByLabel(label).first().fill(String(a.text ?? ''), { timeout: 5000 });
      return `escribió en "${label}"`;
    case 'set_offline':
      await context.setOffline(a.offline === true);
      return a.offline === true ? 'red cortada' : 'red restablecida';
    case 'resize': {
      const w = Math.min(Math.max(Number(a.width) || 0, 200), 3000);
      const h = Math.min(Math.max(Number(a.height) || 0, 200), 3000);
      await page.setViewportSize({ width: w, height: h });
      return `ventana ${w}x${h}`;
    }
    case 'screenshot': {
      mkdirSync(env.shotsDir, { recursive: true });
      const file = join(env.shotsDir, `${env.caseId}-${Date.now()}.png`);
      await page.screenshot({ path: file });
      return `captura guardada en ${file}`;
    }
    default:
      return `herramienta desconocida: ${call.name}`;
  }
}
