// tools.ts — set de tools que Gemini puede invocar para armar el plan
// semanal en background.
//
// Cada tool tiene dos partes:
//   - declaration: el schema que se manda a Gemini en `tools.functionDeclarations`.
//   - handler: la función TS que se ejecuta cuando Gemini llama al tool.
//
// El handler recibe (supabase, args) y devuelve un objeto serializable.
// Si tira error, el caller (gemini_loop) envuelve la excepción en
// { error: "..." } para que Gemini la vea y pueda reaccionar.

import type { SupabaseClient } from "@supabase/supabase-js";

// ─── Schemas (Gemini function declarations) ───────────────────────
//
// Gemini espera un subset de OpenAPI 3.0. type="OBJECT" / "STRING" / "ARRAY" / etc.

export const toolDeclarations = [
  {
    name: "search_exercises",
    description:
      "Busca ejercicios en el catálogo de Free Exercise DB (873 entradas). " +
      "Devuelve hasta 20 resultados con id, nombre, equipo, nivel y músculos. " +
      "USÁ términos del catálogo en query: 'pectoral' (no 'pecho'), 'cuádriceps', " +
      "'isquiotibiales', 'glúteos', 'hombros', 'bíceps', 'tríceps', 'dorsales', " +
      "'espalda baja', 'abdominales', 'pantorrillas', 'trapecio', 'antebrazos'. " +
      "Los IDs devueltos los podés usar después con get_exercise_detail si necesitás " +
      "más info antes de incluir el ejercicio en el plan.",
    parameters: {
      type: "OBJECT",
      properties: {
        query: {
          type: "STRING",
          description:
            "Texto libre. Busca en nombre y en músculos. Ejemplos: 'pectoral', 'sentadilla', 'cuádriceps'.",
        },
        equipment: {
          type: "ARRAY",
          items: { type: "STRING" },
          description:
            "Filtro por equipo. Valores válidos: 'body only', 'dumbbell', 'barbell', 'cable', 'machine', 'kettlebells', 'bands', 'e-z curl bar', 'exercise ball', 'foam roll', 'medicine ball', 'other'. Si no pasás, no filtra.",
        },
        level: {
          type: "ARRAY",
          items: { type: "STRING" },
          description:
            "Filtro por nivel. Valores válidos: 'beginner', 'intermediate', 'expert'. Si no pasás, no filtra.",
        },
        limit: {
          type: "INTEGER",
          description: "Máximo de resultados (1-20). Default 10.",
        },
      },
      required: [],
    },
  },

  {
    name: "get_exercise_detail",
    description:
      "Devuelve el detalle completo de UN ejercicio del catálogo por id, " +
      "incluyendo instrucciones, mecánica (compound/isolation), fuerza (push/pull/static) " +
      "y músculos. Usalo cuando quieras confirmar mecánica antes de incluir un " +
      "ejercicio borderline (ej. para alguien con lesión).",
    parameters: {
      type: "OBJECT",
      properties: {
        exercise_id: {
          type: "STRING",
          description:
            "ID del ejercicio devuelto por search_exercises (ej. 'Barbell_Bench_Press').",
        },
      },
      required: ["exercise_id"],
    },
  },

  {
    name: "read_user_history_summary",
    description:
      "Devuelve resumen del historial reciente del usuario: sesiones completadas/abandonadas, " +
      "y por ejercicio entrenado: peso promedio, peso máximo, reps promedio, sets totales. " +
      "Usalo para decidir progresión (subir peso si completó bien) o regresión " +
      "(bajar volumen si abandonó varias veces). Si el resultado tiene by_exercise vacío " +
      "y total_sessions_completed=0, el usuario no entrenó nada — armá plan más liviano.",
    parameters: {
      type: "OBJECT",
      properties: {
        weeks_back: {
          type: "INTEGER",
          description: "Cuántas semanas hacia atrás mirar. Default 2.",
        },
      },
      required: [],
    },
  },

  {
    name: "read_recent_adjustments",
    description:
      "Devuelve los ajustes recientes hechos por el coach chat: lesiones reportadas " +
      "por el usuario, días en que se redujo volumen, swaps de ejercicio. Lista " +
      "ordenada de más reciente a más viejo. Si hay menciones a una zona específica " +
      "(hombro, rodilla), evitá ejercicios que comprometan esa zona en el plan nuevo.",
    parameters: {
      type: "OBJECT",
      properties: {
        weeks_back: {
          type: "INTEGER",
          description: "Cuántas semanas hacia atrás mirar. Default 2.",
        },
      },
      required: [],
    },
  },

  {
    name: "submit_plan",
    description:
      "Llamá a este tool CUANDO TERMINASTE de armar el plan. El argumento es el plan " +
      "completo en formato JSON con summary, weekly_schedule, workouts, nutrition y " +
      "coach. Después de submit_plan no se aceptan más tool calls — el plan queda " +
      "guardado. Si no llamás submit_plan, el job falla.",
    parameters: {
      type: "OBJECT",
      properties: {
        summary: {
          type: "OBJECT",
          properties: {
            headline: { type: "STRING" },
            motivation: { type: "STRING" },
            daily_calories: { type: "INTEGER" },
            weekly_workouts: { type: "INTEGER" },
          },
          required: ["headline", "motivation", "daily_calories", "weekly_workouts"],
        },
        weekly_schedule: {
          type: "ARRAY",
          items: {
            type: "OBJECT",
            properties: {
              day: { type: "STRING" },
              workout_id: { type: "STRING" },
              rest_day: { type: "BOOLEAN" },
              notes: { type: "STRING" },
            },
            required: ["day", "rest_day"],
          },
        },
        workouts: {
          type: "ARRAY",
          items: {
            type: "OBJECT",
            properties: {
              id: { type: "STRING" },
              name: { type: "STRING" },
              focus: { type: "STRING" },
              duration_min: { type: "INTEGER" },
              exercises: {
                type: "ARRAY",
                items: {
                  type: "OBJECT",
                  properties: {
                    name: { type: "STRING" },
                    catalog_id: {
                      type: "STRING",
                      description:
                        "ID del ejercicio del catálogo (devuelto por search_exercises). Garantiza match 1:1 sin trigram.",
                    },
                    muscle_group: { type: "STRING" },
                    sets: { type: "INTEGER" },
                    reps: { type: "STRING" },
                    rest_seconds: { type: "INTEGER" },
                    technique_notes: { type: "STRING" },
                    alternatives: {
                      type: "ARRAY",
                      items: { type: "STRING" },
                    },
                  },
                  required: [
                    "name",
                    "muscle_group",
                    "sets",
                    "reps",
                    "rest_seconds",
                    "alternatives",
                  ],
                },
              },
            },
            required: ["id", "name", "focus", "duration_min", "exercises"],
          },
        },
        nutrition: {
          type: "OBJECT",
          properties: {
            daily_calories: { type: "INTEGER" },
            protein_g: { type: "INTEGER" },
            carbs_g: { type: "INTEGER" },
            fats_g: { type: "INTEGER" },
            meals: {
              type: "ARRAY",
              items: {
                type: "OBJECT",
                properties: {
                  name: { type: "STRING" },
                  calories: { type: "INTEGER" },
                  suggestions: { type: "ARRAY", items: { type: "STRING" } },
                },
                required: ["name", "calories", "suggestions"],
              },
            },
          },
          required: ["daily_calories", "protein_g", "carbs_g", "fats_g", "meals"],
        },
        coach: {
          type: "OBJECT",
          properties: {
            tone: { type: "STRING" },
            opening_message: { type: "STRING" },
          },
          required: ["tone", "opening_message"],
        },
      },
      required: ["summary", "weekly_schedule", "workouts", "nutrition", "coach"],
    },
  },
];


// ─── Handlers ─────────────────────────────────────────────────────
//
// Cada handler recibe (supabase, args, ctx) y devuelve el JSON que va a
// Gemini como functionResponse. Si tira excepción, gemini_loop la envuelve
// como { error: "..." } para que el modelo pueda reintentar.
//
// `ctx` lleva el user_id porque algunos tools (history, adjustments) lo
// necesitan pero no queremos que la IA pueda spoofearlo via args.

export interface ToolContext {
  userId: string;
}

export type ToolHandler = (
  supabase: SupabaseClient,
  args: Record<string, unknown>,
  ctx: ToolContext,
) => Promise<unknown>;

export const toolHandlers: Record<string, ToolHandler> = {
  search_exercises: async (supabase, args) => {
    const query = (args.query as string | undefined) ?? null;
    const equipment = (args.equipment as string[] | undefined) ?? null;
    const level = (args.level as string[] | undefined) ?? null;
    const limit = (args.limit as number | undefined) ?? 10;

    const { data, error } = await supabase.rpc("search_exercises", {
      p_query: query,
      p_equipment: equipment && equipment.length > 0 ? equipment : null,
      p_level: level && level.length > 0 ? level : null,
      p_limit: Math.min(Math.max(limit, 1), 20),
    });

    if (error) throw new Error(`search_exercises: ${error.message}`);
    return { results: data ?? [], count: (data ?? []).length };
  },

  get_exercise_detail: async (supabase, args) => {
    const exerciseId = args.exercise_id as string;
    if (!exerciseId) throw new Error("exercise_id es requerido");

    const { data, error } = await supabase.rpc("get_exercise_detail", {
      p_id: exerciseId,
    });

    if (error) throw new Error(`get_exercise_detail: ${error.message}`);
    if (!data) return { error: `no encontrado: ${exerciseId}` };
    return data;
  },

  read_user_history_summary: async (supabase, args, ctx) => {
    const weeksBack = (args.weeks_back as number | undefined) ?? 2;
    const { data, error } = await supabase.rpc("read_user_history_summary", {
      p_user_id: ctx.userId,
      p_weeks_back: Math.min(Math.max(weeksBack, 1), 12),
    });
    if (error) throw new Error(`read_user_history_summary: ${error.message}`);
    return data ?? {};
  },

  read_recent_adjustments: async (supabase, args, ctx) => {
    const weeksBack = (args.weeks_back as number | undefined) ?? 2;
    const { data, error } = await supabase.rpc("read_recent_adjustments", {
      p_user_id: ctx.userId,
      p_weeks_back: Math.min(Math.max(weeksBack, 1), 12),
    });
    if (error) throw new Error(`read_recent_adjustments: ${error.message}`);
    return { adjustments: data ?? [] };
  },

  // submit_plan se maneja inline en el loop — no es un handler de DB,
  // es el "exit signal". Devolvemos los args tal cual para que el loop
  // los detecte.
  submit_plan: (_supabase, args) => Promise.resolve({ submitted: true, plan: args }),
};
