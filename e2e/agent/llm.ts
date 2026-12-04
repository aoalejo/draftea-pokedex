import { redact, type AgentConfig } from './config';

export interface ToolCall {
  name: string;
  args: Record<string, unknown>;
}

function fn(name: string, description: string, props: Record<string, string>) {
  const properties = Object.fromEntries(Object.entries(props).map(([k, type]) => [k, { type }]));
  return {
    type: 'function',
    function: {
      name,
      description,
      parameters: { type: 'object', properties, required: Object.keys(props) },
    },
  };
}

export const TOOL_DEFS = [
  fn('navigate', 'Abre una dirección dentro de la app (acepta rutas como /#/pokemon/25).', { url: 'string' }),
  fn('tap', 'Toca un elemento por su etiqueta de accesibilidad.', { label: 'string' }),
  fn('type', 'Escribe texto en el campo con esa etiqueta.', { label: 'string', text: 'string' }),
  fn('set_offline', 'Corta (true) o devuelve (false) la red.', { offline: 'boolean' }),
  fn('resize', 'Cambia el tamaño de la ventana.', { width: 'number', height: 'number' }),
  fn('screenshot', 'Guarda una captura para el reporte. Vos no la ves.', {}),
  fn('finish', 'Termina el caso. verdict: PASS, FAIL o BLOCKED.', {
    verdict: 'string',
    reason: 'string',
  }),
];

/** Un pedido al LLM: solo el caso, el resumen y el árbol actual (D38). */
export async function nextToolCall(
  cfg: AgentConfig,
  messages: { role: string; content: string }[],
  timeoutMs: number,
): Promise<ToolCall> {
  const body: Record<string, unknown> = {
    model: cfg.model,
    messages,
    tools: TOOL_DEFS,
    tool_choice: 'required',
  };
  if (cfg.thinking === 'off') body.chat_template_kwargs = { enable_thinking: false };
  else body.reasoning_effort = cfg.thinking;

  const res = await fetch(`${cfg.baseUrl}/chat/completions`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${cfg.apiKey}` },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(Math.max(1000, timeoutMs)),
  });
  if (!res.ok) {
    const text = redact(await res.text().catch(() => ''), cfg.apiKey);
    throw new Error(`LLM respondió ${res.status}: ${text.slice(0, 200)}`);
  }
  const data = (await res.json()) as any;
  const call = data?.choices?.[0]?.message?.tool_calls?.[0]?.function;
  if (!call?.name) throw new Error('El LLM no devolvió ninguna herramienta');
  try {
    return { name: call.name, args: JSON.parse(call.arguments || '{}') };
  } catch {
    return { name: call.name, args: {} };
  }
}
