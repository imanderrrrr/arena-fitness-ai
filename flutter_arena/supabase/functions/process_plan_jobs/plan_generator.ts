// plan_generator.ts — tool calling loop con Gemini 2.5 Flash.
//
// Flujo:
//   1. buildSystemPrompt(profile, isLowVolumeWeek, weekStart) arma el contexto.
//   2. Primera llamada a Gemini con tools.
//   3. Mientras la respuesta tenga functionCall(s):
//        - Si alguno es submit_plan → break, devolvemos el plan.
//        - Si no, ejecutamos los handlers, agregamos los resultados al chat,
//          re-llamamos a Gemini.
//   4. Si llegamos a MAX_ROUNDS sin submit_plan → fail.
//
// Validación: cuando llega submit_plan, validamos campos mínimos del plan
// antes de devolverlo al caller (process_plan_jobs/index.ts).

import type { SupabaseClient } from "@supabase/supabase-js";
import { toolDeclarations, toolHandlers, type ToolContext } from "./tools.ts";

const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY")!;
const GEMINI_MODEL = "gemini-2.5-flash";
const GEMINI_URL =
  `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${GEMINI_API_KEY}`;

const MAX_ROUNDS = 15;

// ─── Tipos del wire-format de Gemini ──────────────────────────────

interface FunctionCall {
  name: string;
  args: Record<string, unknown>;
}

interface FunctionResponse {
  name: string;
  response: Record<string, unknown>;
}

interface Part {
  text?: string;
  functionCall?: FunctionCall;
  functionResponse?: FunctionResponse;
}

interface Content {
  role: "user" | "model" | "function";
  parts: Part[];
}

interface GeminiResponse {
  candidates?: Array<{
    content?: { parts?: Part[] };
    finishReason?: string;
  }>;
  promptFeedback?: unknown;
}


// ─── Profile + prompt building ────────────────────────────────────

export interface Profile {
  full_name?: string | null;
  nickname?: string | null;
  sex?: string | null;
  age?: number | null;
  weight_kg?: number | null;
  height_cm?: number | null;
  activity?: string | null;
  goal?: string | null;
  injuries?: string[] | null;
  injuries_note?: string | null;
  health_flags?: string[] | null;
  health_note?: string | null;
  allergies?: string[] | null;
  allergies_note?: string | null;
  notes?: string | null;
  place?: string | null;
  days_per_week?: number | null;
  coach_tone?: string | null;
}

function equipmentHintFromPlace(place: string | null | undefined): string {
  switch (place) {
    case "Casa":
      return "body only, dumbbell, bands, kettlebells, exercise ball, foam roll, medicine ball";
    case "Gimnasio":
      return "todos (incluyendo barbell, machine, cable, e-z curl bar)";
    case "Ambos":
      return "todos";
    default:
      return "todos";
  }
}

export function buildSystemPrompt(
  profile: Profile,
  isLowVolumeWeek: boolean,
  weekStart: string,
): string {
  const nickname =
    profile.nickname || profile.full_name?.split(" ")[0] || "campeón";
  const equipmentHint = equipmentHintFromPlace(profile.place);

  const lowVolumeBlock = isLowVolumeWeek
    ? `
\nCONTEXTO IMPORTANTE — semana de re-arranque:
El usuario NO entrenó la semana pasada. Esta semana va MÁS LIVIANO:
  - Volumen total reducido ~30% (menos series por ejercicio o un workout menos).
  - coach.opening_message empático, sin culpa ("volvemos suave", "lo importante es retomar").
Confirmá igualmente con read_user_history_summary antes de armar el plan.`
    : "";

  return `
Sos un coach fitness profesional argentino. Tu tarea es generar el plan SEMANAL
de entrenamiento y nutrición para esta persona, en español rioplatense (vos,
sos, te conviene). El plan aplica a la semana que empieza el ${weekStart}.

TENÉS ACCESO A ESTAS HERRAMIENTAS:
  - search_exercises(query, equipment, level, limit): buscá en el catálogo real
    de 873 ejercicios. SIEMPRE usá esto para elegir ejercicios — no inventes.
  - get_exercise_detail(exercise_id): si dudás sobre la mecánica de un ejercicio.
  - read_user_history_summary(weeks_back): qué entrenó la persona, con qué peso y reps.
  - read_recent_adjustments(weeks_back): lesiones reportadas, swaps, descansos extras.
  - submit_plan(...): TIENE que ser la ÚLTIMA llamada. Entregás el plan completo.

PERFIL:
- Apodo: ${nickname}
- Sexo: ${profile.sex ?? "no especificado"}
- Edad: ${profile.age ?? "?"}
- Peso: ${profile.weight_kg ?? "?"} kg
- Altura: ${profile.height_cm ?? "?"} cm
- Actividad diaria fuera del gym: ${profile.activity ?? "?"}
- Objetivo principal: ${profile.goal ?? "no especificado"}
- Lesiones / molestias: ${(profile.injuries ?? []).join(", ") || "ninguna"}
- Notas sobre lesiones: ${profile.injuries_note || "sin notas"}
- Condiciones de salud: ${(profile.health_flags ?? []).join(", ") || "ninguna"}
- Notas de salud: ${profile.health_note || "sin notas"}
- Alergias / restricciones alimentarias: ${(profile.allergies ?? []).join(", ") || "ninguna"}
- Notas de alergias: ${profile.allergies_note || "sin notas"}
- Notas extra del usuario: ${profile.notes || "ninguna"}
- Lugar de entreno: ${profile.place ?? "no especificado"} → equipamiento sugerido: ${equipmentHint}
- Días por semana de entreno: ${profile.days_per_week ?? "?"}
- Tono deseado del coach: ${profile.coach_tone ?? "amigable"}

PROCESO RECOMENDADO:
1. Llamá a read_user_history_summary para ver qué entrenó y con qué progresión.
2. Si hubo ajustes recientes, llamá a read_recent_adjustments.
3. Para cada workout que vas a armar, llamá a search_exercises filtrando por
   músculo + equipo apropiado al "place" del usuario + nivel. Elegí 6-10
   ejercicios del catálogo.
4. Cuando ya tengas los ejercicios elegidos por workout, llamá a submit_plan.

REGLAS DEL PLAN:
- weekly_schedule: 7 días, "Lunes" a "Domingo". rest_day=true sin entreno,
  contando ${profile.days_per_week} días con workout_id que matchee la lista workouts.
- workouts: una entrada por tipo de día (ej "Tren superior", "Tren inferior").
- exercises: 6-10 por workout. Incluí catalog_id de cada ejercicio (el id
  devuelto por search_exercises) — esto garantiza match 1:1 contra el catálogo.
  Si hay lesión declarada, EVITAR ejercicios que comprometan esa zona.
- alternatives: 2-3 opciones equivalentes por ejercicio (mismo grupo, distinto
  ángulo o equipo).
- nutrition.daily_calories: "Bajar grasa"=déficit 15-20%, "Mantenerme"=mantenimiento,
  "Ganar músculo"=superávit 10%. Base Harris-Benedict.
- protein_g: 1.6-2.0 g/kg para fuerza.
- meals: 4-5 comidas (desayuno, almuerzo, merienda, cena, snack opcional).
- coach.opening_message: 4-6 oraciones CORTAS independientes, ≤15 palabras cada
  una, separadas por punto. Tono indicado, dirigiéndote al APODO (${nickname}).
- summary.motivation: una sola oración corta, realista, sin clichés.${lowVolumeBlock}
`.trim();
}


// ─── Gemini call ──────────────────────────────────────────────────

async function callGeminiWithTools(contents: Content[]): Promise<Part[]> {
  const body = {
    contents,
    tools: [{ functionDeclarations: toolDeclarations }],
    toolConfig: { functionCallingConfig: { mode: "AUTO" } },
    generationConfig: { temperature: 0.7 },
  };

  const res = await fetch(GEMINI_URL, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });

  if (!res.ok) {
    const errBody = await res.text();
    throw new Error(
      `Gemini API ${res.status}: ${errBody.slice(0, 500)}`,
    );
  }

  const result = (await res.json()) as GeminiResponse;
  const parts = result.candidates?.[0]?.content?.parts;
  if (!parts || parts.length === 0) {
    throw new Error(
      `Gemini devolvió respuesta sin parts (finishReason=${result.candidates?.[0]?.finishReason ?? "?"})`,
    );
  }
  return parts;
}


// ─── Tool loop ────────────────────────────────────────────────────

export interface GeneratedPlan {
  data: unknown;
  rounds: number;
  toolCalls: Array<{ name: string; argsSummary: string }>;
}

export async function runToolLoop(
  supabase: SupabaseClient,
  profile: Profile,
  weekStart: string,
  isLowVolumeWeek: boolean,
  userId: string,
): Promise<GeneratedPlan> {
  const ctx: ToolContext = { userId };
  const prompt = buildSystemPrompt(profile, isLowVolumeWeek, weekStart);

  const contents: Content[] = [
    { role: "user", parts: [{ text: prompt }] },
  ];

  const toolCalls: Array<{ name: string; argsSummary: string }> = [];

  for (let round = 1; round <= MAX_ROUNDS; round++) {
    const parts = await callGeminiWithTools(contents);
    contents.push({ role: "model", parts });

    // Recolectar todos los functionCalls de esta respuesta (puede haber varios).
    const calls = parts
      .map((p) => p.functionCall)
      .filter((c): c is FunctionCall => !!c);

    // ¿La IA terminó con submit_plan?
    const submit = calls.find((c) => c.name === "submit_plan");
    if (submit) {
      return {
        data: submit.args,
        rounds: round,
        toolCalls,
      };
    }

    // Si no hubo functionCalls (solo texto), avisamos y le pedimos que use tools.
    if (calls.length === 0) {
      const textPart = parts.find((p) => p.text)?.text ?? "";
      console.warn(
        `[plan_generator] round ${round}: Gemini devolvió texto plano sin tool calls. text="${textPart.slice(0, 200)}"`,
      );
      contents.push({
        role: "user",
        parts: [{
          text:
            "Recordá que tenés que usar las herramientas disponibles y terminar con submit_plan. No me devuelvas texto suelto.",
        }],
      });
      continue;
    }

    // Ejecutar todos los tool calls de la respuesta (en paralelo).
    const responses: FunctionResponse[] = await Promise.all(
      calls.map(async (call) => {
        toolCalls.push({
          name: call.name,
          argsSummary: JSON.stringify(call.args).slice(0, 200),
        });
        const handler = toolHandlers[call.name];
        if (!handler) {
          return {
            name: call.name,
            response: { error: `tool desconocido: ${call.name}` },
          };
        }
        try {
          const result = await handler(supabase, call.args, ctx);
          return { name: call.name, response: { result } };
        } catch (e) {
          const msg = (e as Error).message;
          console.error(
            `[plan_generator] tool ${call.name} fallo: ${msg}`,
          );
          return { name: call.name, response: { error: msg } };
        }
      }),
    );

    // Agregamos los functionResponses al historial para la próxima vuelta.
    contents.push({
      role: "function",
      parts: responses.map((r) => ({ functionResponse: r })),
    });
  }

  throw new Error(
    `Tool loop agotó ${MAX_ROUNDS} rounds sin submit_plan. ` +
      `Tool calls: ${toolCalls.map((t) => t.name).join(", ")}`,
  );
}


// ─── Validación del plan ──────────────────────────────────────────
//
// Sanity check antes de persistir: si Gemini devolvió un plan sin workouts
// o sin weekly_schedule, mejor fallar el job y reintentar que guardar basura.

export function validatePlan(data: unknown): void {
  if (!data || typeof data !== "object") {
    throw new Error("plan: no es un objeto");
  }
  const d = data as Record<string, unknown>;
  const required = ["summary", "weekly_schedule", "workouts", "nutrition", "coach"];
  for (const key of required) {
    if (!(key in d)) {
      throw new Error(`plan: falta campo requerido '${key}'`);
    }
  }
  const workouts = d.workouts as unknown[];
  if (!Array.isArray(workouts) || workouts.length === 0) {
    throw new Error("plan: workouts vacío");
  }
  const schedule = d.weekly_schedule as unknown[];
  if (!Array.isArray(schedule) || schedule.length !== 7) {
    throw new Error(
      `plan: weekly_schedule debe tener 7 días, tiene ${Array.isArray(schedule) ? schedule.length : "?"}`,
    );
  }
}


// ─── Entry point ──────────────────────────────────────────────────

export async function generatePlanForUser(
  supabase: SupabaseClient,
  userId: string,
  profile: Profile,
  weekStart: string,
  isLowVolumeWeek: boolean,
): Promise<GeneratedPlan> {
  const result = await runToolLoop(
    supabase,
    profile,
    weekStart,
    isLowVolumeWeek,
    userId,
  );
  validatePlan(result.data);
  return result;
}
