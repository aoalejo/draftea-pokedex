// Configuración del runner: solo de process.env (nada se carga de archivos).
export type Thinking = 'off' | 'low' | 'high' | 'xhigh';

export interface AgentConfig {
  baseUrl: string;
  apiKey: string;
  model: string;
  thinking: Thinking;
  maxParallel: number;
}

const THINKING: Thinking[] = ['off', 'low', 'high', 'xhigh'];

/** Devuelve la configuración o la lista de variables que faltan. */
export function loadConfig(
  env: NodeJS.ProcessEnv,
): { config: AgentConfig } | { missing: string[] } {
  const missing = ['LLM_BASE_URL', 'LLM_API_KEY', 'LLM_MODEL'].filter((k) => !env[k]?.trim());
  if (missing.length) return { missing };
  const thinking = (env.LLM_THINKING ?? 'off').trim() as Thinking;
  const parallel = Number.parseInt(env.LLM_MAX_PARALLEL ?? '4', 10);
  return {
    config: {
      baseUrl: env.LLM_BASE_URL!.trim().replace(/\/+$/, ''),
      apiKey: env.LLM_API_KEY!.trim(),
      model: env.LLM_MODEL!.trim(),
      thinking: THINKING.includes(thinking) ? thinking : 'off',
      maxParallel: Number.isFinite(parallel) && parallel > 0 ? parallel : 4,
    },
  };
}

/** Quita la clave de cualquier texto que pueda llegar a un log o al reporte. */
export function redact(text: string, apiKey: string): string {
  return apiKey ? text.split(apiKey).join('[REDACTED]') : text;
}

/**
 * Resuelve [raw] contra la app (acepta rutas como `/#/pokemon/25`) y la devuelve solo si
 * queda en el mismo origen que [appUrl]. Cualquier otro puerto o host de localhost es otra
 * cosa, no la app: en la primera corrida el agente terminó en `localhost:3000` y en
 * `http://localhost`.
 */
export function appTarget(raw: string, appUrl: string): string | null {
  try {
    const app = new URL(appUrl);
    const u = new URL(raw, app);
    return isLocalUrl(u.href) && u.origin === app.origin ? u.href : null;
  } catch {
    return null;
  }
}

export function isLocalUrl(raw: string): boolean {
  try {
    const u = new URL(raw);
    return (
      (u.protocol === 'http:' || u.protocol === 'https:') &&
      ['localhost', '127.0.0.1', '[::1]'].includes(u.hostname)
    );
  } catch {
    return false;
  }
}
