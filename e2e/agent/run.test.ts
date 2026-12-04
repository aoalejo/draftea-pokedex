import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { appTarget, isLocalUrl, loadConfig } from './config';
import { normalizeVerdict, runAgent } from './run';

const KEY = 'sk-test-SECRET-123';

function listen(handler: Parameters<typeof createServer>[1]) {
  return new Promise<{ url: string; close: () => void }>((ok) => {
    const s = createServer(handler).listen(0, '127.0.0.1', () =>
      ok({ url: `http://localhost:${(s.address() as AddressInfo).port}`, close: () => s.close() }),
    );
  });
}

test('faltan variables: lo informa y no hay config', () => {
  assert.deepEqual((loadConfig({}) as any).missing, ['LLM_BASE_URL', 'LLM_API_KEY', 'LLM_MODEL']);
});

test('solo localhost y veredicto desconocido es FAIL', () => {
  assert.equal(isLocalUrl('http://localhost:8080/'), true);
  assert.equal(isLocalUrl('https://example.com/'), false);
  assert.equal(normalizeVerdict('quizás'), 'FAIL');
});

test('solo se navega dentro del origen de la app', () => {
  const app = 'http://localhost:8091/';
  assert.equal(appTarget('/#/pokemon/25', app), 'http://localhost:8091/#/pokemon/25');
  assert.equal(appTarget('http://localhost:8091/#/', app), 'http://localhost:8091/#/');
  assert.equal(appTarget('http://localhost:3000/', app), null);
  assert.equal(appTarget('http://localhost/', app), null);
  assert.equal(appTarget('https://example.com/', app), null);
});

test('LLM falso: secuencia fija hasta PASS, URL externa rechazada, clave oculta', async () => {
  const app = await listen((_, res) => {
    res.setHeader('content-type', 'text/html');
    res.end('<button aria-label="Entrar">Entrar</button><p>hola</p>');
  });
  const requests: any[] = [];
  const script = [
    { name: 'navigate', args: { url: 'https://example.com/' } },
    { name: 'tap', args: { label: 'Entrar' } },
    { name: 'finish', args: { verdict: 'PASS', reason: `ok ${KEY}` } },
  ];
  const llm = await listen((req, res) => {
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      requests.push({ auth: req.headers.authorization, body: JSON.parse(body) });
      const c = script[requests.length - 1];
      res.setHeader('content-type', 'application/json');
      res.end(
        JSON.stringify({
          choices: [
            {
              message: {
                tool_calls: [{ function: { name: c.name, arguments: JSON.stringify(c.args) } }],
              },
            },
          ],
        }),
      );
    });
  });

  const dir = mkdtempSync(join(tmpdir(), 'agent-'));
  const casesDir = join(dir, 'casos');
  mkdirSync(casesDir);
  writeFileSync(join(casesDir, 'CU-001.md'), '# caso de prueba');
  const outDir = join(dir, 'out');

  const logs: string[] = [];
  const origLog = console.log;
  console.log = (...a) => logs.push(a.join(' '));
  let results;
  try {
    results = await runAgent(
      { appUrl: app.url, casesDir, outDir },
      {
        LLM_BASE_URL: `${llm.url}/v1`,
        LLM_API_KEY: KEY,
        LLM_MODEL: 'fake',
        LLM_THINKING: 'off',
      },
    );
  } finally {
    console.log = origLog;
    app.close();
    llm.close();
  }

  assert.equal(results[0].verdict, 'PASS');
  assert.match(results[0].steps[0], /RECHAZADO/);
  assert.equal(requests.length, 3);
  assert.equal(requests[0].auth, `Bearer ${KEY}`);
  assert.deepEqual(requests[0].body.chat_template_kwargs, { enable_thinking: false });
  assert.equal(requests[0].body.reasoning_effort, undefined);
  const report = readFileSync(join(outDir, 'report.html'), 'utf8');
  assert.match(report, /PASS/);
  assert.match(report, /# caso de prueba/, 'el reporte muestra el caso');
  const firstPrompt = requests[0].body.messages[1].content;
  assert.match(firstPrompt, /PASO 1 DE 75 \(te quedan 74/);
  assert.doesNotMatch(firstPrompt, /QUEDAN POCOS PASOS/);
  assert.ok(!report.includes(KEY) && !logs.join('\n').includes(KEY));
});
