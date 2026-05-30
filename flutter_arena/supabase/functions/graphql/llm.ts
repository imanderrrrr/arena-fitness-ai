// Abstracción de LLM provider. Permite cambiar entre Gemini (cloud) y
// cualquier endpoint OpenAI-compatible (LM Studio, Ollama, Groq, Together)
// vía variables de entorno, sin tocar el código de los resolvers.
//
// Política de selección:
//   1. Si LLM_BASE_URL está seteada → usa endpoint OpenAI-compatible.
//      - Body: { model, messages, response_format: { type: "json_schema", json_schema: { ... } } }
//      - LM Studio acepta JSON schema directamente (modelo de Qwen 2.5+).
//   2. Si no → fallback a Gemini con responseSchema (comportamiento histórico).
//
// Esto NO contiene lógica de negocio: solo transporte. Los prompts y los
// schemas viven en los resolvers — acá solo elegimos el provider y
// devolvemos el JSON parseado.

/**
 * Imagen adjunta a un prompt multimodal (ej: análisis de comida por foto).
 * Requiere un modelo con visión: Gemini 2.5 Flash lo soporta nativamente; en
 * un endpoint OpenAI-compatible hay que cargar un modelo VL (ej Qwen2.5-VL).
 */
export interface LLMImage {
  /** MIME type (ej: 'image/jpeg', 'image/png', 'image/webp'). */
  mimeType: string;
  /** Datos de la imagen en base64 SIN el prefijo `data:`. */
  base64: string;
}

export interface LLMCallOptions {
  /** Prompt completo (system + user mezclados; el wrapper se encarga). */
  prompt: string;
  /**
   * JSON schema (subset de OpenAPI 3) que el modelo debe respetar.
   * Mismo formato que usa Gemini en responseSchema — para LM Studio
   * lo envolvemos en {type:"json_schema", json_schema:{...}}.
   */
  schema: Record<string, unknown>;
  /**
   * Imágenes adjuntas para prompts multimodales. Opcional — si está vacío
   * o ausente la llamada es texto puro (comportamiento histórico).
   */
  images?: LLMImage[];
  /** Default 0.5. */
  temperature?: number;
  /** Nombre lógico para logs/debug, no se envía al modelo. */
  taskName?: string;
}

/** El JSON parseado tal como lo devolvió el modelo. */
export type LLMResult = Record<string, unknown>;

const GEMINI_MODEL = "gemini-2.5-flash";

export async function callLLM(opts: LLMCallOptions): Promise<LLMResult> {
  const baseUrl = Deno.env.get("LLM_BASE_URL");
  if (baseUrl && baseUrl.length > 0) {
    return callOpenAICompatible(baseUrl, opts);
  }
  return callGemini(opts);
}

// ─── OpenAI-compatible (LM Studio / Ollama / Groq) ──────────────────

async function callOpenAICompatible(
  baseUrl: string,
  opts: LLMCallOptions,
): Promise<LLMResult> {
  // API key opcional. LM Studio acepta cualquier valor (incluso vacío);
  // Groq/Together/OpenAI requieren uno real.
  const apiKey = Deno.env.get("LLM_API_KEY") ?? "lm-studio";
  // El nombre del modelo. Para LM Studio puede ser el identifier (ej
  // "qwen2.5-7b-instruct") — si no se setea, dejamos que el server elija
  // el que tiene cargado (LM Studio respeta el primer modelo cargado).
  const model = Deno.env.get("LLM_MODEL") ?? "local-model";

  const url = `${baseUrl.replace(/\/$/, "")}/chat/completions`;

  // Content multimodal: si hay imágenes, el mensaje pasa de string a array de
  // parts (formato OpenAI vision). Si no, queda como string plano (histórico).
  const images = opts.images ?? [];
  const userContent = images.length > 0
    ? [
      { type: "text", text: opts.prompt },
      ...images.map((img) => ({
        type: "image_url",
        image_url: { url: `data:${img.mimeType};base64,${img.base64}` },
      })),
    ]
    : opts.prompt;

  const body = {
    model,
    messages: [{ role: "user", content: userContent }],
    temperature: opts.temperature ?? 0.5,
    response_format: {
      type: "json_schema",
      json_schema: {
        // Nombre arbitrario, requerido por la spec.
        name: opts.taskName ?? "response",
        // strict:true intenta forzar el schema en clientes que lo soportan
        // (OpenAI 4o, LM Studio reciente). Si el modelo no lo soporta lo
        // ignora, no rompe la request.
        strict: true,
        schema: opts.schema,
      },
    },
  };

  const res = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Authorization": `Bearer ${apiKey}`,
    },
    body: JSON.stringify(body),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(
      `LLM ${res.status} (${baseUrl}): ${errText.slice(0, 400)}`,
    );
  }

  const result = await res.json();
  const content = result?.choices?.[0]?.message?.content;
  if (typeof content !== "string" || content.length === 0) {
    throw new Error(
      `LLM devolvió respuesta vacía. Raw: ${
        JSON.stringify(result).slice(0, 300)
      }`,
    );
  }

  try {
    return JSON.parse(content) as LLMResult;
  } catch (e) {
    throw new Error(
      `LLM JSON inválido: ${(e as Error).message}. First 300 chars: ${
        content.slice(0, 300)
      }`,
    );
  }
}

// ─── Gemini (cloud) ─────────────────────────────────────────────────

async function callGemini(opts: LLMCallOptions): Promise<LLMResult> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) {
    throw new Error(
      "Ningún provider configurado: ni LLM_BASE_URL ni GEMINI_API_KEY están seteadas.",
    );
  }

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${apiKey}`;

  // Parts multimodales: el texto primero, luego cada imagen como inline_data.
  // Gemini 2.5 Flash acepta inline_data hasta ~20 MB por request.
  const parts: Array<Record<string, unknown>> = [{ text: opts.prompt }];
  for (const img of opts.images ?? []) {
    parts.push({
      inline_data: { mime_type: img.mimeType, data: img.base64 },
    });
  }

  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: opts.schema,
        temperature: opts.temperature ?? 0.5,
      },
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Gemini ${res.status}: ${errText.slice(0, 400)}`);
  }

  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (typeof text !== "string" || text.length === 0) {
    throw new Error("Gemini devolvió respuesta vacía");
  }

  try {
    return JSON.parse(text) as LLMResult;
  } catch (e) {
    throw new Error(`Gemini JSON inválido: ${(e as Error).message}`);
  }
}
