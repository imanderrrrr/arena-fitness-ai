import { GraphQLError } from "graphql";
import type { SupabaseClient, User } from "@supabase/supabase-js";
import { callLLM } from "./llm.ts";
import {
  combineAllergens,
  detectAllergensFromText,
  partitionUserAllergies,
  type StandardAllergen,
} from "./allergens.ts";
import {
  extractIngredients,
  extractMacros,
  extractSteps,
  fetchRecipeDetail,
  ingredientsBlob,
  type IngredientLite,
  type RecipeDetail,
  searchRecipes,
} from "./spoonacular.ts";
import {
  extractSearchQuery,
  ingredientsBlobEs,
  translateRecipe,
} from "./translation.ts";

export interface GraphQLContext {
  supabase: SupabaseClient;
  user: User | null;
  /** Raw bearer token sin prefix (para checks de role en endpoints admin). */
  bearerToken?: string | null;
}

/**
 * Verifica si el bearer token es un JWT con `role: service_role`.
 * Decoder simple sin verificar firma (Supabase ya la verificó en el gateway).
 */
async function checkServiceRole(ctx: GraphQLContext): Promise<boolean> {
  const token = ctx.bearerToken;
  if (!token) return false;
  const parts = token.split(".");
  if (parts.length !== 3) return false;
  try {
    const padded = parts[1] + "=".repeat((4 - parts[1].length % 4) % 4);
    const json = atob(padded.replace(/-/g, "+").replace(/_/g, "/"));
    const claims = JSON.parse(json) as { role?: string };
    return claims.role === "service_role";
  } catch (_) {
    return false;
  }
}

/**
 * Traduce una lista de nombres de ejercicios en inglés a español rioplatense.
 * Una sola llamada a Gemini Flash con responseSchema array.
 */
async function translateBatch(englishNames: string[]): Promise<string[]> {
  if (englishNames.length === 0) return [];
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");

  const prompt =
    `Traducí estos nombres de ejercicios de fitness al español rioplatense (Argentina). Devolveme un JSON array con las traducciones EN EL MISMO ORDEN. Mantené nombres reconocibles (ej: "Bench Press" → "Press de banca", "Squat" → "Sentadilla", "Romanian Deadlift" → "Peso muerto rumano"). NADA de markdown.

Nombres:
${englishNames.map((n, i) => `${i + 1}. ${n}`).join("\n")}`;

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: {
          type: "array",
          items: { type: "string" },
        },
        temperature: 0.2,
      },
    }),
  });
  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Gemini ${res.status}: ${err.slice(0, 300)}`);
  }
  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini devolvió respuesta vacía");
  try {
    const arr = JSON.parse(text) as string[];
    if (arr.length !== englishNames.length) {
      // Si el array no matchea, lo aceptamos pero con padding.
      while (arr.length < englishNames.length) arr.push("");
    }
    return arr;
  } catch (e) {
    throw new Error(`Gemini JSON inválido: ${(e as Error).message}`);
  }
}

// ─── Enum mapping ─────────────────────────────────────────────────
const sexToDb: Record<string, string> = { HOMBRE: "Hombre", MUJER: "Mujer" };
const sexFromDb: Record<string, string> = { Hombre: "HOMBRE", Mujer: "MUJER" };

const activityToDb: Record<string, string> = {
  SEDENTARIO: "sedentario",
  DE_PIE: "de_pie",
  FISICO: "fisico",
};
const activityFromDb: Record<string, string> = {
  sedentario: "SEDENTARIO",
  de_pie: "DE_PIE",
  fisico: "FISICO",
};

const placeToDb: Record<string, string> = {
  CASA: "Casa",
  GIMNASIO: "Gimnasio",
  AMBOS: "Ambos",
};
const placeFromDb: Record<string, string> = {
  Casa: "CASA",
  Gimnasio: "GIMNASIO",
  Ambos: "AMBOS",
};

// ─── Profile mapping ──────────────────────────────────────────────
function mapProfileRow(row: Record<string, unknown>) {
  return {
    id: row.id,
    email: row.email ?? null,
    fullName: row.full_name ?? null,
    avatarUrl: row.avatar_url ?? null,
    nickname: row.nickname ?? null,
    sex: row.sex ? sexFromDb[row.sex as string] ?? null : null,
    age: row.age ?? null,
    weightKg: row.weight_kg !== null && row.weight_kg !== undefined
      ? Number(row.weight_kg)
      : null,
    heightCm: row.height_cm ?? null,
    activity: row.activity
      ? activityFromDb[row.activity as string] ?? null
      : null,
    injuries: row.injuries ?? [],
    injuriesNote: row.injuries_note ?? null,
    healthFlags: row.health_flags ?? [],
    healthNote: row.health_note ?? null,
    notes: row.notes ?? null,
    allergies: row.allergies ?? [],
    allergiesNote: row.allergies_note ?? null,
    goal: row.goal ?? null,
    place: row.place ? placeFromDb[row.place as string] ?? null : null,
    daysPerWeek: row.days_per_week ?? null,
    coachTone: row.coach_tone ?? null,
    onboardingCompleted: row.onboarding_completed ?? false,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

// ─── Plan mapping ─────────────────────────────────────────────────
// Gemini outputs snake_case JSON; we map it to camelCase for GraphQL.
function mapPlanRow(row: Record<string, unknown>) {
  const data = row.data as Record<string, unknown> | null;
  return {
    id: row.id,
    generatedAt: row.generated_at,
    status: row.status,
    errorMessage: row.error_message ?? null,
    data: data && Object.keys(data).length > 0 ? mapPlanData(data) : null,
    weekStartDate: row.week_start_date ?? null,
    generationSource: row.generation_source ?? null,
  };
}

// Devuelve el lunes (YYYY-MM-DD) de la semana ISO a la que pertenece la fecha.
// Coincide con monday_of_week() en SQL. Opera en UTC para alinearse con
// parseClientDate(), que crea la fecha a mediodía UTC.
function mondayOfWeek(clientDate: string): string {
  const d = parseClientDate(clientDate);
  const dow = d.getUTCDay(); // 0=domingo, 1=lunes, ...
  const daysFromMonday = dow === 0 ? 6 : dow - 1;
  const monday = new Date(d);
  monday.setUTCDate(d.getUTCDate() - daysFromMonday);
  return monday.toISOString().slice(0, 10);
}

// Clamp un valor numérico a un rango razonable. Si el valor es NaN, infinito,
// negativo, o fuera de rango "humano" (típico de alucinación de LLMs chicos
// como Qwen 7B), devuelve `fallback`. Si está dentro del rango pero no es
// entero, lo redondea.
function safeInt(
  value: unknown,
  min: number,
  max: number,
  fallback: number,
): number {
  const n = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(n)) return fallback;
  const rounded = Math.round(n);
  if (rounded < min || rounded > max) return fallback;
  return rounded;
}

// Detecta caracteres no-latinos (CJK, árabe, cirílico, emojis, etc) en un
// string. Qwen 2.5 7B es un modelo chino y a veces se va al mandarín para
// nombres aunque el prompt pida español. Si pasa, usamos el fallback.
const NON_LATIN_REGEX = /[^\x00-\x7FáéíóúüñÁÉÍÓÚÜÑ¿¡°·€$%&'"\(\)\-:;,.!?\/\\\s]/;

function safeLatin(value: unknown, fallback: string): string {
  if (typeof value !== "string" || value.trim().length === 0) return fallback;
  if (NON_LATIN_REGEX.test(value)) return fallback;
  return value;
}

function mapPlanData(d: Record<string, unknown>) {
  const summary = (d.summary ?? {}) as Record<string, unknown>;
  const nutrition = (d.nutrition ?? {}) as Record<string, unknown>;
  const coach = (d.coach ?? {}) as Record<string, unknown>;

  return {
    summary: {
      headline: safeLatin(summary.headline, "Tu plan"),
      motivation: safeLatin(summary.motivation, "Esta semana, paso a paso."),
      dailyCalories: safeInt(summary.daily_calories, 1000, 5000, 2000),
      weeklyWorkouts: safeInt(summary.weekly_workouts, 1, 7, 3),
    },
    weeklySchedule: ((d.weekly_schedule as unknown[]) ?? []).map((day) => {
      const x = day as Record<string, unknown>;
      return {
        day: safeLatin(x.day, "Día"),
        workoutId: x.workout_id ?? null,
        restDay: x.rest_day ?? false,
        notes: typeof x.notes === "string" ? safeLatin(x.notes, "") : null,
      };
    }),
    workouts: ((d.workouts as unknown[]) ?? []).map((w, i) => {
      const x = w as Record<string, unknown>;
      return {
        id: safeLatin(x.id, `workout_${i + 1}`),
        name: safeLatin(x.name, `Entrenamiento ${i + 1}`),
        focus: safeLatin(x.focus, "Full body"),
        durationMin: safeInt(x.duration_min, 15, 180, 45),
        exercises: ((x.exercises as unknown[]) ?? []).map((e, j) => {
          const ex = e as Record<string, unknown>;
          return {
            name: safeLatin(ex.name, `Ejercicio ${j + 1}`),
            catalogId:
              typeof ex.catalog_id === "string" && ex.catalog_id.length > 0
                ? ex.catalog_id
                : null,
            muscleGroup: safeLatin(ex.muscle_group, "general"),
            sets: safeInt(ex.sets, 1, 10, 3),
            reps: safeLatin(ex.reps, "10-12"),
            restSeconds: safeInt(ex.rest_seconds, 15, 300, 60),
            techniqueNotes:
              typeof ex.technique_notes === "string"
                ? safeLatin(ex.technique_notes, "")
                : null,
            alternatives: Array.isArray(ex.alternatives)
              ? (ex.alternatives as unknown[]).map((alt, k) =>
                safeLatin(alt, `Alternativa ${k + 1}`)
              )
              : [],
            suggestedWeightKg: ex.suggested_weight_kg ?? null,
          };
        }),
      };
    }),
    nutrition: {
      dailyCalories: safeInt(nutrition.daily_calories, 1000, 5000, 2000),
      proteinG: safeInt(nutrition.protein_g, 30, 400, 120),
      carbsG: safeInt(nutrition.carbs_g, 50, 700, 250),
      fatsG: safeInt(nutrition.fats_g, 20, 250, 70),
      meals: ((nutrition.meals as unknown[]) ?? []).map((m, i) => {
        const meal = m as Record<string, unknown>;
        return {
          name: safeLatin(meal.name, `Comida ${i + 1}`),
          calories: safeInt(meal.calories, 50, 2500, 400),
          suggestions: Array.isArray(meal.suggestions)
            ? (meal.suggestions as unknown[]).map((s, k) =>
              safeLatin(s, `Opción ${k + 1}`)
            )
            : [],
        };
      }),
    },
    coach: {
      tone: safeLatin(coach.tone, "amigable"),
      openingMessage: safeLatin(
        coach.opening_message,
        "Hoy es un buen día. Empezamos suave. Cada paso suma. Vos podés.",
      ),
    },
  };
}

// ─── OnboardingInput → DB patch ───────────────────────────────────
interface OnboardingInput {
  nickname?: string;
  sex?: keyof typeof sexToDb;
  age?: number;
  weightKg?: number;
  heightCm?: number;
  activity?: keyof typeof activityToDb;
  injuries?: string[];
  injuriesNote?: string;
  healthFlags?: string[];
  healthNote?: string;
  notes?: string;
  allergies?: string[];
  allergiesNote?: string;
  goal?: string;
  place?: keyof typeof placeToDb;
  daysPerWeek?: number;
  coachTone?: string;
}

function buildPatch(input: OnboardingInput): Record<string, unknown> {
  const patch: Record<string, unknown> = {};
  if (input.nickname !== undefined) patch.nickname = input.nickname;
  if (input.sex !== undefined) patch.sex = sexToDb[input.sex];
  if (input.age !== undefined) patch.age = input.age;
  if (input.weightKg !== undefined) patch.weight_kg = input.weightKg;
  if (input.heightCm !== undefined) patch.height_cm = input.heightCm;
  if (input.activity !== undefined) patch.activity = activityToDb[input.activity];
  if (input.injuries !== undefined) patch.injuries = input.injuries;
  if (input.injuriesNote !== undefined) patch.injuries_note = input.injuriesNote;
  if (input.healthFlags !== undefined) patch.health_flags = input.healthFlags;
  if (input.healthNote !== undefined) patch.health_note = input.healthNote;
  if (input.notes !== undefined) patch.notes = input.notes;
  if (input.allergies !== undefined) patch.allergies = input.allergies;
  if (input.allergiesNote !== undefined) patch.allergies_note = input.allergiesNote;
  if (input.goal !== undefined) patch.goal = input.goal;
  if (input.place !== undefined) patch.place = placeToDb[input.place];
  if (input.daysPerWeek !== undefined) patch.days_per_week = input.daysPerWeek;
  if (input.coachTone !== undefined) patch.coach_tone = input.coachTone;
  return patch;
}

function requireUser(ctx: GraphQLContext): User {
  if (!ctx.user) {
    throw new GraphQLError("Unauthenticated", {
      extensions: { code: "UNAUTHENTICATED" },
    });
  }
  return ctx.user;
}

async function fetchProfile(ctx: GraphQLContext, userId: string) {
  const { data, error } = await ctx.supabase
    .from("profiles")
    .select("*")
    .eq("id", userId)
    .maybeSingle();

  if (error) {
    throw new GraphQLError(`DB error: ${error.message}`, {
      extensions: { code: "DB_ERROR" },
    });
  }
  if (!data) {
    throw new GraphQLError("Profile row missing — trigger failed?", {
      extensions: { code: "PROFILE_MISSING" },
    });
  }
  return data;
}

// ─── Date helpers (server-side decisions about "today") ─────────
// El cliente reporta su fecha local en YYYY-MM-DD; el backend decide
// qué workout/estado le corresponde. Nada de timezone gymnastics.

const DAYS_ES_MONDAY_FIRST = [
  "Lunes",
  "Martes",
  "Miércoles",
  "Jueves",
  "Viernes",
  "Sábado",
  "Domingo",
] as const;

const DAYS_SHORT_MONDAY_FIRST = ["L", "M", "X", "J", "V", "S", "D"] as const;

function parseClientDate(s: string): Date {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) {
    throw new GraphQLError(
      `clientDate inválido: '${s}'. Esperado YYYY-MM-DD.`,
      { extensions: { code: "BAD_INPUT" } },
    );
  }
  // Mediodía UTC para neutralizar saltos por DST/offset.
  return new Date(`${s}T12:00:00Z`);
}

/** Lunes=0 ... Domingo=6, calculado en UTC para que coincida con parseClientDate. */
function mondayFirstIndex(date: Date): number {
  const d = date.getUTCDay(); // 0=Dom ... 6=Sáb
  return d === 0 ? 6 : d - 1;
}

/** Normaliza nombres de día que Gemini puede devolver con variaciones de tilde/caja. */
function normalizeDayName(raw: string): string {
  const stripped = raw
    .toLowerCase()
    .trim()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, ""); // quita combining diacritics
  const map: Record<string, string> = {
    lunes: "Lunes",
    martes: "Martes",
    miercoles: "Miércoles",
    jueves: "Jueves",
    viernes: "Viernes",
    sabado: "Sábado",
    domingo: "Domingo",
    // Por si Gemini devuelve abreviado
    lun: "Lunes",
    mar: "Martes",
    mie: "Miércoles",
    jue: "Jueves",
    vie: "Viernes",
    sab: "Sábado",
    dom: "Domingo",
  };
  return map[stripped] ?? raw;
}

interface MappedPlanDay {
  day: string;
  workoutId: string | null;
  restDay: boolean;
  notes: string | null;
}

interface MappedPlanWorkout {
  id: string;
  name: string;
  focus: string;
  durationMin: number;
  exercises: unknown[];
}

interface MappedPlanData {
  weeklySchedule: MappedPlanDay[];
  workouts: MappedPlanWorkout[];
}

function findScheduleEntry(
  schedule: MappedPlanDay[],
  dayName: string,
): MappedPlanDay | undefined {
  return schedule.find((s) => normalizeDayName(s.day) === dayName);
}

function findWorkoutById(
  workouts: MappedPlanWorkout[],
  id: string | null,
): MappedPlanWorkout | null {
  if (!id) return null;
  return workouts.find((w) => w.id === id) ?? null;
}

function formatDateISO(d: Date): string {
  const y = d.getUTCFullYear().toString().padStart(4, "0");
  const m = (d.getUTCMonth() + 1).toString().padStart(2, "0");
  const day = d.getUTCDate().toString().padStart(2, "0");
  return `${y}-${m}-${day}`;
}

function addDays(d: Date, n: number): Date {
  return new Date(d.getTime() + n * 86400_000);
}

/** Rango Lun-Dom (inclusive) de la semana que contiene la fecha. */
function weekRange(date: Date): { start: Date; end: Date } {
  const idx = mondayFirstIndex(date);
  const start = addDays(date, -idx);
  const end = addDays(start, 6);
  return { start, end };
}

// ─── Session mapping ───────────────────────────────────────────
interface SessionRow {
  id: string;
  plan_id: string | null;
  workout_id: string;
  workout_name: string;
  workout_focus: string | null;
  local_date: string;
  started_at: string;
  completed_at: string | null;
  duration_seconds: number | null;
  status: string;
  // Cuando viene de un join `.select('*, exercise_logs(*)')`.
  exercise_logs?: LogRow[];
}

interface LogRow {
  id: string;
  session_id: string;
  exercise_index: number;
  exercise_name: string;
  muscle_group: string | null;
  set_number: number;
  reps: number;
  weight_kg: number | string;
  logged_at: string;
}

function mapLogRow(r: LogRow) {
  return {
    id: r.id,
    exerciseIndex: r.exercise_index,
    exerciseName: r.exercise_name,
    muscleGroup: r.muscle_group,
    setNumber: r.set_number,
    reps: r.reps,
    weightKg: Number(r.weight_kg ?? 0),
    loggedAt: r.logged_at,
  };
}

function mapSessionRow(r: SessionRow) {
  const logs = (r.exercise_logs ?? []).map(mapLogRow);
  // Orden estable: por exerciseIndex, luego setNumber.
  logs.sort((a, b) =>
    a.exerciseIndex - b.exerciseIndex || a.setNumber - b.setNumber
  );
  const totalVolumeKg = logs.reduce((acc, l) => acc + l.reps * l.weightKg, 0);
  return {
    id: r.id,
    planId: r.plan_id,
    workoutId: r.workout_id,
    workoutName: r.workout_name,
    workoutFocus: r.workout_focus,
    localDate: r.local_date,
    startedAt: r.started_at,
    completedAt: r.completed_at,
    durationSeconds: r.duration_seconds,
    status: r.status,
    logs,
    totalSets: logs.length,
    totalVolumeKg: Math.round(totalVolumeKg * 10) / 10,
  };
}

/**
 * Streak = días distintos consecutivos con sesión completada, contando hacia
 * atrás desde clientDate. Tolera que el día más reciente sea hoy o ayer
 * (la racha no se rompe hasta que pase un día completo sin entrenar después
 * del último entreno).
 */
function computeStreak(
  completedDaysDesc: string[],
  clientDate: string,
): number {
  if (completedDaysDesc.length === 0) return 0;
  const today = parseClientDate(clientDate).getTime();
  const dayMs = 86400_000;
  const last = parseClientDate(completedDaysDesc[0]).getTime();
  if (today - last > dayMs) return 0; // gap > 1 día → roto

  let streak = 0;
  let expected = last;
  for (const d of completedDaysDesc) {
    const dMs = parseClientDate(d).getTime();
    if (dMs === expected) {
      streak++;
      expected -= dayMs;
    } else if (dMs < expected) {
      break;
    }
    // dMs > expected no debería pasar (orden desc).
  }
  return streak;
}

// ─── Exercise technique (Gemini on-demand + cache) ──────────────
interface PlanExerciseLite {
  name: string;
  muscle_group?: string;
  muscleGroup?: string;
  sets: number;
  reps: string;
  rest_seconds?: number;
  restSeconds?: number;
  technique_notes?: string | null;
  techniqueNotes?: string | null;
}

const techniqueResponseSchema = {
  type: "object",
  properties: {
    steps: { type: "array", items: { type: "string" } },
    warnings: { type: "array", items: { type: "string" } },
    muscles_worked: { type: "array", items: { type: "string" } },
    equipment: { type: "string", nullable: true },
    level: { type: "string", nullable: true },
    video_url: { type: "string", nullable: true },
    video_search_query: { type: "string" },
  },
  required: ["steps", "warnings", "muscles_worked", "video_search_query"],
};

async function callGeminiTechnique(
  exerciseName: string,
  muscleGroup: string,
): Promise<Record<string, unknown>> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");
  const prompt =
    `Sos un coach fitness. Para el ejercicio "${exerciseName}" del grupo muscular "${muscleGroup}", generá JSON con:
- steps: 4-6 pasos numerados claros para ejecutarlo bien, en español rioplatense (vos, mantené, bajá).
- warnings: 1-3 advertencias o "cuidá" que el usuario debe saber para no lesionarse.
- muscles_worked: lista de músculos involucrados (ej: "Pectoral mayor", "Tríceps", "Deltoides anterior").
- equipment: tipo de equipo necesario (ej: "Mancuernas", "Barra olímpica", "Sin equipo", "Polea"). null si no aplica.
- level: "Principiante" | "Intermedio" | "Avanzado".
- video_url: si conocés un video específico bueno de YouTube para este ejercicio, dame el URL completo (https://www.youtube.com/watch?v=...). Si NO estás seguro de que el URL existe, dejá null.
- video_search_query: SIEMPRE devolveme una query útil para buscar en YouTube (ej: "Press de banca con mancuernas técnica correcta").

JSON estricto. NADA de markdown.`;

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: techniqueResponseSchema,
        temperature: 0.4,
      },
    }),
  });
  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Gemini ${res.status}: ${err.slice(0, 300)}`);
  }
  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini devolvió respuesta vacía");
  try {
    return JSON.parse(text) as Record<string, unknown>;
  } catch (e) {
    throw new Error(`Gemini JSON inválido: ${(e as Error).message}`);
  }
}

function normalizeExerciseName(s: string): string {
  return s.toLowerCase().trim().replace(/\s+/g, " ");
}

/** Reutilizamos la misma normalización para suggestion keys de recetas. */
function normalizeSuggestion(s: string): string {
  return s.toLowerCase().trim().replace(/\s+/g, " ");
}

/**
 * Mapea el nombre que Gemini pone a cada comida del plan a los `dish_types`
 * de Spoonacular que conviene buscar en el catálogo. Match laxo: el resolver
 * usa `overlaps()` así un valor del catálogo basta para matchear.
 *
 * Gemini puede generar variantes ("Snack Opcional", "Colación", "Brunch",
 * "Almuerzo o Cena") — normalizamos lowercase + sin acentos antes.
 */
function dishTypesForMealName(mealName: string): string[] {
  const n = mealName
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .trim();

  if (n.includes("desayuno") || n.includes("brunch") || n.includes("manana")) {
    return ["breakfast", "morning meal", "brunch"];
  }
  if (n.includes("almuerzo") || n.includes("lunch")) {
    return ["lunch", "main course", "main dish"];
  }
  if (n.includes("cena") || n.includes("dinner")) {
    return ["dinner", "main course", "main dish"];
  }
  if (
    n.includes("merienda") || n.includes("snack") || n.includes("colacion")
  ) {
    return ["snack", "appetizer", "beverage", "drink", "side dish"];
  }
  if (n.includes("postre") || n.includes("dessert")) {
    return ["dessert"];
  }
  // Fallback: no filtramos por dish_type, dejamos solo el filtro de kcal.
  return [];
}

// ─── Meal recipe (Gemini on-demand + cache per user) ────────────
const mealRecipeResponseSchema = {
  type: "object",
  properties: {
    prep_minutes: { type: "integer" },
    servings: { type: "integer" },
    calories: { type: "integer" },
    protein_g: { type: "integer" },
    carbs_g: { type: "integer" },
    fats_g: { type: "integer" },
    ingredients: {
      type: "array",
      items: {
        type: "object",
        properties: {
          name: { type: "string" },
          quantity: { type: "string" },
        },
        required: ["name", "quantity"],
      },
    },
    steps: { type: "array", items: { type: "string" } },
    coach_tip: { type: "string" },
  },
  required: [
    "prep_minutes",
    "servings",
    "calories",
    "protein_g",
    "carbs_g",
    "fats_g",
    "ingredients",
    "steps",
    "coach_tip",
  ],
};

// ─── Coach tip para una receta del catálogo ────────────────────────
// Mucho más rápido que generar la receta entera (~200 tokens vs ~600).

const COACH_TIP_SCHEMA = {
  type: "object",
  properties: {
    coach_tip: { type: "string" },
  },
  required: ["coach_tip"],
};

// ─── Análisis de comida por foto (Gemini Vision) ───────────────────
// Schema que el modelo multimodal debe respetar. Macros = TOTALES de la
// porción visible (no por 100 g). `confidence` y `is_food` dejan que el
// cliente maneje fotos ambiguas o que no son comida.
const MEAL_ANALYSIS_SCHEMA = {
  type: "object",
  properties: {
    is_food: { type: "boolean" },
    dish_name: { type: "string" },
    portion_description: { type: "string" },
    confidence: { type: "string", enum: ["alta", "media", "baja"] },
    calories: { type: "integer" },
    protein_g: { type: "integer" },
    carbs_g: { type: "integer" },
    fats_g: { type: "integer" },
    components: {
      type: "array",
      items: {
        type: "object",
        properties: {
          name: { type: "string" },
          quantity: { type: "string" },
          calories: { type: "integer" },
        },
        required: ["name", "quantity", "calories"],
      },
    },
  },
  required: [
    "is_food",
    "dish_name",
    "portion_description",
    "confidence",
    "calories",
    "protein_g",
    "carbs_g",
    "fats_g",
    "components",
  ],
};

function buildMealPhotoPrompt(): string {
  return `Sos un nutricionista argentino experto en estimar valores nutricionales a partir de una foto de comida.

Analizá la foto y devolvé tu mejor estimación de lo que hay en el plato.

REGLAS:
1. Identificá el plato con un nombre corto en español rioplatense (ej: "Milanesa con puré", "Bowl de pollo y arroz", "Ensalada César con pollo").
2. Estimá la porción VISIBLE de forma realista (ej: "1 plato · ~350 g", "1 taza · ~200 g", "2 unidades").
3. Estimá calorías y macros (proteínas, carbohidratos y grasas en gramos) TOTALES de la porción que se ve — NO por 100 g.
4. Desglosá los componentes principales del plato. Cada uno con su cantidad estimada y sus calorías aproximadas. Máximo 6 componentes.
5. confidence: "alta" si la comida es clara y reconocible; "media" si hay dudas de porción o ingredientes; "baja" si la foto es borrosa, ambigua o la comida está parcialmente tapada.
6. Si en la foto NO hay comida (una persona, un objeto, un paisaje, una pantalla, etc.), poné is_food=false, dish_name describiendo brevemente qué ves, todos los macros en 0 y components vacío.
7. Sé honesto con la incertidumbre: mejor una estimación razonable y redondeada que un número con falsa precisión.

Devolvé SOLO el JSON con los campos del schema. Nada de markdown ni texto fuera del JSON.`;
}

// ─── Tip diario del coach (LLM corto, contextualizado por día) ──
async function generateDailyCoachTip(
  profile: Record<string, unknown>,
  todayDescriptor: string,
): Promise<string> {
  const nickname = (profile.nickname as string) ||
    (profile.full_name as string | null)?.split(" ")[0] || "campeón";
  const goal = (profile.goal as string | null) ?? "tu objetivo";
  const tone = (profile.coach_tone as string | null) ?? "directo";
  const injuries = ((profile.injuries as string[]) ?? []).join(", ");
  const health = ((profile.health_flags as string[]) ?? []).join(", ");

  const prompt =
    `Sos un coach fitness argentino. Generá UN tip motivacional CORTO (1 oración, MÁXIMO 25 palabras) en español rioplatense (vos, mantené, dale).

CONTEXTO DEL DÍA:
- Usuario: ${nickname}
- Objetivo: ${goal}
- Tono deseado: ${tone}
- Lesiones / cuidados: ${injuries || "ninguno"}
- Salud: ${health || "sin condiciones especiales"}
- Hoy le toca: ${todayDescriptor}

REGLAS:
1. Una SOLA oración. Sin punto final opcional, pero NO armes párrafos.
2. Llamá al usuario por su apodo (${nickname}) cuando agregue valor — no es obligatorio.
3. Conectá el mensaje con lo que toca HOY (${todayDescriptor}). Si es descanso, refuerza recuperación, no entreno. Si es entreno, no recetes descanso.
4. NADA de clichés ("vos podés", "el dolor es temporal"). Sé específico.
5. Si hay lesión o cuidado, mencionalo solo si suma — no en todas.
6. NO digas "Hola" ni "Mirá" ni saludos genéricos. Empezá con la acción/idea.

EJEMPLOS de buenos tips:
- "Para ganar músculo, hoy le metés constancia: 8 ejercicios bien hechos pesan más que 15 a las apuradas."
- "Día de descanso no es pausa, es la otra mitad del trabajo — dormí bien."
- "Cuidá el hombro en cada press, ${nickname}: si duele, bajá el peso, no la calidad."

Devolveme JSON con un solo campo "coach_tip".`;

  const result = await callLLM({
    prompt,
    schema: COACH_TIP_SCHEMA,
    temperature: 0.7,
    taskName: "daily_coach_tip",
  });
  return String(result.coach_tip ?? "").trim();
}

async function generateCoachTipForRecipe(args: {
  suggestion: string;
  recipeName: string;
  calories: number;
  proteinG: number;
  profile: Record<string, unknown>;
}): Promise<string> {
  const { suggestion, recipeName, calories, proteinG, profile } = args;
  const nickname = (profile.nickname as string) ||
    (profile.full_name as string | null)?.split(" ")[0] || "campeón";
  const goal = (profile.goal as string | null) ?? "tu objetivo";

  const prompt =
    `Sos un coach de nutrición argentino. Para esta receta del plan, escribí
un coach_tip CORTO (1-2 oraciones, máximo 35 palabras) en español rioplatense
(vos, mantené, comé). El tip debe ser ESPECÍFICO a la receta y al objetivo
del usuario — no genérico.

USUARIO: ${nickname} — objetivo: ${goal}.
SUGERENCIA DEL PLAN: ${suggestion}
RECETA: ${recipeName} (${calories} kcal, ${proteinG} g de proteína por porción)

Reglas:
- Llamá al usuario por su apodo (${nickname}).
- Conectá la receta con su objetivo (${goal}). Ejemplo: "Para bajar grasa, esta
  receta te aporta ${proteinG} g de proteína sin pasarte de calorías."
- NO repitas trivialidades. Nada de "comé sano" ni "balanceá tu dieta".
- NADA de markdown.

Devolveme JSON con un solo campo "coach_tip".`;

  const result = await callLLM({
    prompt,
    schema: COACH_TIP_SCHEMA,
    temperature: 0.6,
    taskName: "meal_coach_tip",
  });
  return String(result.coach_tip ?? "");
}

// ─── Ingest de una receta de Spoonacular al catálogo ───────────────
//
// 1. Busca por nombre (max 10 resultados).
// 2. Por cada resultado, fetch detail y verifica que NO contenga alergenos
//    del user. Devuelve el primero compatible.
// 3. Traduce con Qwen.
// 4. Upsert a recipes_catalog. La próxima vez que alguien (incluso otro
//    user) pida una receta similar, va a hit del catálogo.

interface CatalogRow {
  id: string;
  source: string;
  name_es: string | null;
  name_en: string;
  ingredients_es: IngredientLite[] | null;
  ingredients_en: IngredientLite[];
  steps_es: string[] | null;
  steps_en: string[];
  servings: number;
  ready_in_minutes: number | null;
  calories_per_serving: number;
  protein_g: number;
  carbs_g: number;
  fats_g: number;
  fiber_g: number | null;
  dish_types: string[];
  cuisines: string[];
  diets: string[];
  allergens: string[];
  image_url: string | null;
  source_url: string | null;
}

async function ingestSpoonacularRecipe(
  ctx: GraphQLContext,
  query: string,
  knownAllergens: StandardAllergen[],
  customTerms: string[],
): Promise<CatalogRow | null> {
  // 0. Simplificar la sugerencia (frase descriptiva en español) a 2-4
  //    keywords en inglés. Spoonacular es un API en inglés y rechaza
  //    queries largas.
  const searchQuery = await extractSearchQuery(query);
  console.log(`[ingestSpoonacular] "${query}" → "${searchQuery}"`);

  // 1. Búsqueda — pedimos varios candidatos para descartar incompatibles.
  // Pasamos `intolerances` para que Spoonacular ya pre-filtre lo más
  // grueso (ahorra una vuelta más adelante).
  const intolerances = knownAllergens
    .map((a) => {
      // Spoonacular usa nombres ligeramente distintos:
      switch (a) {
        case "treeNut":
          return "tree nut";
        default:
          return a;
      }
    })
    .join(",");

  const hits = await searchRecipes({
    query: searchQuery,
    number: 10,
    intolerances: intolerances || undefined,
  });
  if (hits.length === 0) {
    console.log(`[ingestSpoonacular] 0 results for query "${searchQuery}"`);
    return null;
  }
  console.log(`[ingestSpoonacular] ${hits.length} hits for "${searchQuery}"`);

  // 2. Detail + filtrado local por allergens (defensa en profundidad).
  for (const hit of hits) {
    let detail: RecipeDetail;
    try {
      detail = await fetchRecipeDetail(hit.id);
    } catch (e) {
      console.error(
        `[ingestSpoonacular] detail(${hit.id}) failed:`,
        (e as Error).message,
      );
      continue;
    }

    const ingredientsEn = extractIngredients(detail);
    const stepsEn = extractSteps(detail);
    const blobEn = ingredientsBlob(detail);
    if (ingredientsEn.length === 0 || stepsEn.length === 0) {
      // Receta sin pasos o sin ingredientes — descartamos.
      continue;
    }

    // Detectar alergenos combinando flags de Spoonacular + scan keywords.
    const detected = detectAllergensFromText(
      blobEn + " " + stepsEn.join(" "),
    );
    const allergens = combineAllergens(
      {
        dairyFree: detail.dairyFree,
        glutenFree: detail.glutenFree,
        diets: detail.diets,
      },
      detected,
    );

    // ¿Choca con alergias conocidas del user?
    if (allergens.some((a) => knownAllergens.includes(a))) continue;
    // ¿Choca con términos libres?
    const blobLower = (blobEn + " " + stepsEn.join(" ")).toLowerCase();
    if (
      customTerms.some((t) => t.length >= 3 && blobLower.includes(t))
    ) continue;

    // 3. Traducir. Si falla, igual cacheamos la versión EN para no perder
    //    los 1-2 puntos que gastamos en Spoonacular.
    let translation:
      | { name_es: string; ingredients_es: IngredientLite[]; steps_es: string[] }
      | null = null;
    try {
      translation = await translateRecipe(detail.title, ingredientsEn, stepsEn);
    } catch (e) {
      console.error(
        `[ingestSpoonacular] translation failed:`,
        (e as Error).message,
      );
      // No abortar: guardamos sin traducción y dejamos que un job posterior
      // la complete.
    }

    const macros = extractMacros(detail);
    const row: CatalogRow = {
      id: `spoonacular:${detail.id}`,
      source: "spoonacular",
      name_en: detail.title,
      ingredients_en: ingredientsEn,
      steps_en: stepsEn,
      name_es: translation?.name_es ?? null,
      ingredients_es: translation?.ingredients_es ?? null,
      steps_es: translation?.steps_es ?? null,
      servings: detail.servings ?? 1,
      ready_in_minutes: detail.readyInMinutes ?? null,
      calories_per_serving: macros.calories,
      protein_g: macros.proteinG,
      carbs_g: macros.carbsG,
      fats_g: macros.fatsG,
      fiber_g: macros.fiberG,
      dish_types: detail.dishTypes ?? [],
      cuisines: detail.cuisines ?? [],
      diets: detail.diets ?? [],
      allergens,
      image_url: detail.image,
      source_url: detail.sourceUrl,
    };

    // 4. Upsert. source_id no es PK; usamos id="spoonacular:<id>" como PK
    //    para combinar fuentes en una sola tabla.
    const { error } = await ctx.supabase
      .from("recipes_catalog")
      .upsert({
        id: row.id,
        source: row.source,
        source_id: String(detail.id),
        name_en: row.name_en,
        ingredients_en: row.ingredients_en,
        steps_en: row.steps_en,
        ingredients_blob_en: blobEn,
        name_es: row.name_es,
        ingredients_es: row.ingredients_es,
        steps_es: row.steps_es,
        ingredients_blob_es: row.ingredients_es
          ? ingredientsBlobEs(row.ingredients_es)
          : "",
        servings: row.servings,
        ready_in_minutes: row.ready_in_minutes,
        calories_per_serving: row.calories_per_serving,
        protein_g: row.protein_g,
        carbs_g: row.carbs_g,
        fats_g: row.fats_g,
        fiber_g: row.fiber_g,
        dish_types: row.dish_types,
        cuisines: row.cuisines,
        diets: row.diets,
        allergens: row.allergens,
        image_url: row.image_url,
        source_url: row.source_url,
      }, { onConflict: "id" });

    if (error) {
      console.error("[ingestSpoonacular] upsert failed:", error.message);
      // No abortar — devolvemos el row igual aunque no haya entrado al cache.
    }
    return row;
  }

  return null;
}

// ─── Construye la respuesta MealRecipe a partir de una fila del catálogo ──

/**
 * Limpia el campo `original` del ingrediente: si quedó contaminado con
 * metadata del prompt de traducción (ej '1 cup chopped onion (name="...",
 * amount=...)'), tiene paréntesis sin cerrar (truncado) o es absurdamente
 * largo, devuelve "" para que el caller use `amount + unit` como fallback.
 */
function cleanIngredientOriginal(original: string | undefined): string {
  if (!original) return "";
  const s = original.trim();
  if (s.length === 0) return "";
  // Contaminación del prompt: "name=", "amount=", "unit=".
  if (/\b(name|amount|unit)=/i.test(s)) return "";
  // Demasiado largo → probable alucinación. Una cantidad razonable es <80 chars.
  if (s.length > 80) return "";
  // Paréntesis desbalanceados (truncado a mitad).
  const open = (s.match(/\(/g) ?? []).length;
  const close = (s.match(/\)/g) ?? []).length;
  if (open !== close) return "";
  return s;
}

function catalogRowToResponse(
  row: CatalogRow,
  coachTip: string,
  source: string,
) {
  // Si la traducción no llegó (translation failed), devolvemos EN como fallback.
  const ingredients = row.ingredients_es ?? row.ingredients_en;
  return {
    title: row.name_es ?? row.name_en,
    prepMinutes: row.ready_in_minutes ?? 20,
    servings: row.servings,
    calories: row.calories_per_serving,
    proteinG: row.protein_g,
    carbsG: row.carbs_g,
    fatsG: row.fats_g,
    ingredients: ingredients.map((i) => ({
      name: i.name,
      // Defensa en profundidad: si el `original` está contaminado, usamos
      // "amount + unit" como fallback limpio.
      quantity: cleanIngredientOriginal(i.original) ||
        `${i.amount > 0 ? i.amount : ""} ${i.unit}`.trim(),
    })),
    steps: row.steps_es ?? row.steps_en,
    coachTip,
    source,
  };
}

interface MealRecipeData {
  prep_minutes?: number;
  servings?: number;
  calories?: number;
  protein_g?: number;
  carbs_g?: number;
  fats_g?: number;
  ingredients?: Array<{ name?: string; quantity?: string }>;
  steps?: string[];
  coach_tip?: string;
}

function buildMealRecipeResponse(
  display: string,
  data: MealRecipeData,
  source: string,
) {
  return {
    title: display,
    prepMinutes: data.prep_minutes ?? 15,
    servings: data.servings ?? 1,
    calories: data.calories ?? 0,
    proteinG: data.protein_g ?? 0,
    carbsG: data.carbs_g ?? 0,
    fatsG: data.fats_g ?? 0,
    ingredients: (data.ingredients ?? []).map((i) => ({
      name: i.name ?? "",
      quantity: i.quantity ?? "",
    })),
    steps: data.steps ?? [],
    coachTip: data.coach_tip ?? "",
    source,
  };
}

// ─── Cálculo algorítmico de peso sugerido ──────────────────────
// No usa IA. Combina: peso corporal del usuario, metadata del catálogo
// (mechanic, equipment), grupo muscular, objetivo y sexo.
//
// Resultado: kg por mancuerna/barra para alcanzar fallo cerca del rango de
// reps planificado. Conservador por defecto — el usuario ajusta arriba si
// le parece poco.

interface SuggestWeightInput {
  exerciseName: string;
  muscleGroup: string;
  bodyWeightKg: number | null;
  sex: string | null; // 'Hombre' | 'Mujer' | null
  goal: string | null;
  catalogEquipment: string | null;
  catalogMechanic: string | null; // 'compound' | 'isolation'
}

function computeSuggestedWeight(input: SuggestWeightInput): number {
  const { bodyWeightKg, sex, goal, catalogEquipment, catalogMechanic } = input;
  const name = input.exerciseName.toLowerCase();
  const muscle = input.muscleGroup.toLowerCase();
  if (!bodyWeightKg || bodyWeightKg < 30) return 0;

  // Bodyweight inequívoco → 0.
  const isBodyweight = (catalogEquipment ?? "").toLowerCase() === "body only" ||
    (catalogEquipment ?? "").toLowerCase() === "none" ||
    /push-up|flexion|abdomi|plancha|plank|burpee|dominada(?! con peso)|pull-up(?! con peso)|chin-up(?! con peso)/
      .test(name);
  if (isBodyweight) return 0;

  // Detectar compound principal por nombre.
  const compoundPrincipal = [
    "press de banca", "press banca", "bench press",
    "sentadilla con barra", "back squat",
    "peso muerto", "deadlift",
    "press militar", "overhead press",
    "remo con barra", "barbell row",
  ];
  const isCompoundPrincipal = compoundPrincipal.some((k) => name.includes(k));

  // Mechanic del catálogo si está.
  const mech = (catalogMechanic ?? "").toLowerCase();
  const isIsolationMech = mech === "isolation";

  // Coeficiente base según objetivo + sexo.
  // Sexo solo desbalancea ~15% (mujer levanta menos absoluto que hombre
  // del mismo peso corporal, en compound). Para isolation casi no.
  const sexFactor = sex === "Mujer" ? 0.85 : 1.0;
  let goalFactor: number;
  switch (goal) {
    case "Ganar músculo":
      goalFactor = 1.1;
      break;
    case "Bajar grasa":
      goalFactor = 0.85;
      break;
    default:
      goalFactor = 1.0;
  }

  // Porcentaje del peso corporal según tipo de ejercicio.
  let pct: number;
  if (isCompoundPrincipal) {
    pct = 0.55; // intermedio típico
  } else if (isIsolationMech ||
    /curl|extension|extensi|laterale|lateral raise|frontal|frontal raise|tríceps|biceps|bíceps|tricep/
      .test(name)) {
    pct = 0.12;
  } else {
    // Compound secundario / accessory.
    pct = 0.30;
  }

  // Si es por mancuerna, el peso es POR mancuerna (no por par).
  const isDumbbell = (catalogEquipment ?? "").toLowerCase() === "dumbbell" ||
    /mancuerna/.test(name);
  if (isDumbbell) pct *= 0.45; // típicamente la mitad de la barra equivalente

  const raw = bodyWeightKg * pct * goalFactor * sexFactor;
  // Redondeo a 0.5 kg.
  return Math.max(0, Math.round(raw * 2) / 2);
}

/** Cache lazy del profile en ctx para evitar refetch entre resolvers de campo. */
async function getCachedProfile(
  ctx: GraphQLContext,
): Promise<Record<string, unknown> | null> {
  const c = ctx as GraphQLContext & {
    _profileCache?: Record<string, unknown> | null;
  };
  if (c._profileCache !== undefined) return c._profileCache;
  if (!ctx.user) {
    c._profileCache = null;
    return null;
  }
  try {
    const profile = await fetchProfile(ctx, ctx.user.id);
    c._profileCache = profile;
    return profile;
  } catch (_) {
    c._profileCache = null;
    return null;
  }
}

/** Cache lazy de metadata del catálogo por nombre del ejercicio. */
async function getCachedCatalogMeta(
  ctx: GraphQLContext,
  exerciseName: string,
): Promise<{ equipment: string | null; mechanic: string | null } | null> {
  const c = ctx as GraphQLContext & {
    _catalogMetaCache?: Map<string, { equipment: string | null; mechanic: string | null }>;
  };
  if (!c._catalogMetaCache) c._catalogMetaCache = new Map();
  const cacheKey = normalizeExerciseName(exerciseName);
  if (c._catalogMetaCache.has(cacheKey)) {
    return c._catalogMetaCache.get(cacheKey)!;
  }
  const { data } = await ctx.supabase.rpc("match_exercise_in_catalog", {
    q: exerciseName,
    threshold: 0.35,
  });
  const match = (data as Array<Record<string, unknown>> | null)?.[0];
  const meta = match
    ? {
      equipment: (match.equipment as string | null) ?? null,
      mechanic: null as string | null, // catálogo lo tiene como 'mechanic' pero no lo exponemos en match_function; lo agregamos abajo via name heuristic
    }
    : null;
  if (meta !== null) c._catalogMetaCache.set(cacheKey, meta);
  return meta;
}

/**
 * Llama Gemini con los datos del catálogo (inglés) y devuelve TODO traducido
 * al español rioplatense, más warnings, coach_tip y video_search_query.
 *
 * Una sola llamada por ejercicio (cacheado server-side después).
 */
async function callGeminiTranslateCatalog(input: {
  exerciseName: string;
  muscleGroup: string;
  englishInstructions: string[];
  englishMuscles: string[];
  englishEquipment: string | null;
  englishLevel: string | null;
}): Promise<{
  steps: string[];
  muscles_worked: string[];
  equipment: string | null;
  level: string | null;
  warnings: string[];
  coach_tip: string;
  video_search_query: string;
}> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");

  const prompt =
    `Sos un coach fitness argentino. Te paso datos en inglés del ejercicio "${input.exerciseName}" (${input.muscleGroup}) sacados de una base estándar. Tu tarea: traducir TODO al español rioplatense (vos, mantené, bajá, sentí) y agregar warnings + coach_tip + video_search_query.

DATOS EN INGLÉS:
- Pasos: ${JSON.stringify(input.englishInstructions)}
- Músculos: ${JSON.stringify(input.englishMuscles)}
- Equipment: ${input.englishEquipment ?? "null"}
- Nivel: ${input.englishLevel ?? "null"}

DEVOLVÉ JSON con:
- steps: array de strings con los MISMOS pasos traducidos al español rioplatense, sin sumar ni quitar pasos. Naturales y claros.
- muscles_worked: músculos traducidos (ej "chest" -> "Pectoral mayor", "triceps" -> "Tríceps", "abdominals" -> "Abdominales").
- equipment: en español (ej "dumbbell" -> "Mancuernas", "barbell" -> "Barra", "body only" -> "Sin equipo", "cable" -> "Polea", "machine" -> "Máquina"). null si era null.
- level: "Principiante" | "Intermedio" | "Avanzado". null si era null.
- warnings: 1-3 cuidados/advertencias específicas del ejercicio para no lesionarse.
- coach_tip: 1-2 oraciones del coach, honestas y útiles, no genéricas.
- video_search_query: query útil para YouTube (ej: "Press de banca con mancuernas técnica correcta").

NADA de markdown. JSON estricto.`;

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: {
          type: "object",
          properties: {
            steps: { type: "array", items: { type: "string" } },
            muscles_worked: { type: "array", items: { type: "string" } },
            equipment: { type: "string", nullable: true },
            level: { type: "string", nullable: true },
            warnings: { type: "array", items: { type: "string" } },
            coach_tip: { type: "string" },
            video_search_query: { type: "string" },
          },
          required: [
            "steps",
            "muscles_worked",
            "warnings",
            "coach_tip",
            "video_search_query",
          ],
        },
        temperature: 0.4,
      },
    }),
  });
  if (!res.ok) {
    throw new Error(`Gemini ${res.status}: ${(await res.text()).slice(0, 200)}`);
  }
  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini vacío");
  return JSON.parse(text);
}

/**
 * Llama Gemini para generar warnings + coach_tip + video_search_query.
 * Lo usa el resolver cuando matchea catálogo (los pasos/músculos/equipment
 * ya están traducidos en BD; solo falta este contenido "personal").
 */
async function callGeminiCoachExtras(
  exerciseName: string,
  muscleGroup: string,
): Promise<{
  warnings: string[];
  coach_tip: string;
  video_search_query: string;
}> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");

  const prompt =
    `Sos un coach fitness argentino. Para el ejercicio "${exerciseName}" (${muscleGroup}), devolveme JSON con:
- warnings: 1-3 cuidados/advertencias específicas para no lesionarse, en español rioplatense.
- coach_tip: 1-2 oraciones del coach, honestas y útiles. NO genéricas (no "concentrate en la técnica"). Algo concreto y específico al ejercicio. Ej: "Si te molesta el hombro en el descenso, achicá el rango o pasá a una variante inclinada."
- video_search_query: query útil para YouTube (ej: "Press de banca con mancuernas técnica correcta").
NADA de markdown.`;

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: {
          type: "object",
          properties: {
            warnings: { type: "array", items: { type: "string" } },
            coach_tip: { type: "string" },
            video_search_query: { type: "string" },
          },
          required: ["warnings", "coach_tip", "video_search_query"],
        },
        temperature: 0.5,
      },
    }),
  });
  if (!res.ok) {
    throw new Error(`Gemini ${res.status}: ${(await res.text()).slice(0, 200)}`);
  }
  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini vacío");
  return JSON.parse(text);
}

/**
 * Llama Gemini SOLO para generar un coach_tip y video_search_query
 * personalizados al ejercicio. Más rápido que el endpoint completo.
 */
async function callGeminiCoachTip(
  exerciseName: string,
  muscleGroup: string,
): Promise<{ coach_tip: string; video_search_query: string }> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");

  const prompt =
    `Sos un coach fitness argentino. Para el ejercicio "${exerciseName}" (${muscleGroup}), devolveme JSON con:
- coach_tip: 1-2 oraciones en español rioplatense (vos, mantené, etc), con un consejo concreto y útil de coach. Honesto, no genérico. Ejemplo: "Si te molesta el hombro, bajá un poco el peso y subí el rango de reps. La forma manda."
- video_search_query: query útil para YouTube (ej: "Press de banca con mancuernas técnica correcta").
NADA de markdown.`;

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseSchema: {
          type: "object",
          properties: {
            coach_tip: { type: "string" },
            video_search_query: { type: "string" },
          },
          required: ["coach_tip", "video_search_query"],
        },
        temperature: 0.5,
      },
    }),
  });
  if (!res.ok) {
    throw new Error(`Gemini ${res.status}: ${(await res.text()).slice(0, 200)}`);
  }
  const result = await res.json();
  const text = result?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini vacío");
  return JSON.parse(text);
}

const CATALOG_IMG_BASE =
  "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/";

interface TechniqueData {
  steps?: string[];
  warnings?: string[];
  muscles_worked?: string[];
  equipment?: string | null;
  level?: string | null;
  images?: string[];
  video_url?: string | null;
  video_search_query?: string;
  coach_tip?: string;
  source?: string;
}

function buildTechniqueResponse(
  ex: PlanExerciseLite,
  data: TechniqueData,
) {
  const restSeconds = ex.restSeconds ?? ex.rest_seconds ?? 60;
  const imageUrls = (data.images ?? []).map((p) =>
    p.startsWith("http") ? p : CATALOG_IMG_BASE + p
  );
  return {
    exerciseName: ex.name,
    muscleGroup: ex.muscleGroup ?? ex.muscle_group ?? "",
    equipment: data.equipment ?? null,
    level: data.level ?? null,
    sets: ex.sets,
    reps: ex.reps,
    restSeconds,
    steps: data.steps ?? [],
    warnings: data.warnings ?? [],
    musclesWorked: data.muscles_worked ?? [],
    videoUrl: data.video_url ?? null,
    videoSearchQuery: data.video_search_query ?? `${ex.name} técnica`,
    imageUrls,
    source: data.source ?? "gemini",
    coachTip: data.coach_tip ?? "",
  };
}

async function fetchActivePlanWorkout(
  ctx: GraphQLContext,
  userId: string,
  workoutId: string,
): Promise<
  { planId: string; workout: MappedPlanWorkout } | null
> {
  const { data, error } = await ctx.supabase
    .from("plans")
    .select("id, data")
    .eq("user_id", userId)
    .eq("status", "ready")
    .order("generated_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error || !data) return null;
  const planData = data.data as Record<string, unknown>;
  if (!planData) return null;
  // mapPlanData espera camelCase pero plans.data tiene snake_case (Gemini).
  // Reusamos mapPlanData para normalizar.
  const mapped = mapPlanData(planData);
  const workouts = mapped.workouts as MappedPlanWorkout[];
  const workout = workouts.find((w) => w.id === workoutId);
  if (!workout) return null;
  return { planId: data.id as string, workout };
}

// ─── Gemini ───────────────────────────────────────────────────────
// JSON schema (subset of OpenAPI 3.0) for structured output.
const planResponseSchema = {
  type: "object",
  properties: {
    summary: {
      type: "object",
      properties: {
        headline: { type: "string" },
        motivation: { type: "string" },
        daily_calories: { type: "integer", minimum: 1000, maximum: 5000 },
        weekly_workouts: { type: "integer", minimum: 1, maximum: 7 },
      },
      required: ["headline", "motivation", "daily_calories", "weekly_workouts"],
    },
    weekly_schedule: {
      type: "array",
      items: {
        type: "object",
        properties: {
          day: { type: "string" },
          workout_id: { type: "string", nullable: true },
          rest_day: { type: "boolean" },
          notes: { type: "string", nullable: true },
        },
        required: ["day", "rest_day"],
      },
    },
    workouts: {
      type: "array",
      items: {
        type: "object",
        properties: {
          id: { type: "string" },
          name: { type: "string" },
          focus: { type: "string" },
          exercises: {
            type: "array",
            items: {
              type: "object",
              properties: {
                name: { type: "string" },
                catalog_id: { type: "string" },
                muscle_group: { type: "string" },
                sets: { type: "integer", minimum: 1, maximum: 10 },
                reps: { type: "string" },
                rest_seconds: { type: "integer", minimum: 15, maximum: 300 },
                technique_notes: { type: "string", nullable: true },
                alternatives: { type: "array", items: { type: "string" } },
              },
              required: ["name", "catalog_id", "muscle_group", "sets", "reps", "rest_seconds", "alternatives"],
            },
          },
          duration_min: { type: "integer", minimum: 15, maximum: 180 },
        },
        required: ["id", "name", "focus", "duration_min", "exercises"],
      },
    },
    nutrition: {
      type: "object",
      properties: {
        daily_calories: { type: "integer", minimum: 1000, maximum: 5000 },
        protein_g: { type: "integer", minimum: 30,   maximum: 400 },
        carbs_g:   { type: "integer", minimum: 50,   maximum: 700 },
        fats_g:    { type: "integer", minimum: 20,   maximum: 250 },
        meals: {
          type: "array",
          items: {
            type: "object",
            properties: {
              name: { type: "string" },
              calories: { type: "integer", minimum: 50, maximum: 2500 },
              suggestions: { type: "array", items: { type: "string" } },
            },
            required: ["name", "calories", "suggestions"],
          },
        },
      },
      required: ["daily_calories", "protein_g", "carbs_g", "fats_g", "meals"],
    },
    coach: {
      type: "object",
      properties: {
        tone: { type: "string" },
        opening_message: { type: "string" },
      },
      required: ["tone", "opening_message"],
    },
  },
  required: ["summary", "weekly_schedule", "workouts", "nutrition", "coach"],
};

interface ShortlistEntry {
  id: string;
  spanish_name: string | null;
  name: string;
  equipment: string | null;
  spanish_equipment: string | null;
  level: string | null;
  primary_muscle: string;
}

function formatShortlist(rows: ShortlistEntry[]): string {
  // Agrupamos por músculo primario para que el LLM vea bloques cohesivos
  // y elija ejercicios balanceados.
  const grouped = new Map<string, ShortlistEntry[]>();
  for (const r of rows) {
    const key = r.primary_muscle || "Otros";
    if (!grouped.has(key)) grouped.set(key, []);
    grouped.get(key)!.push(r);
  }
  const lines: string[] = [];
  for (const [muscle, items] of grouped) {
    lines.push(`### ${muscle}`);
    for (const it of items) {
      const displayName = it.spanish_name ?? it.name;
      const equip = it.spanish_equipment ?? it.equipment ?? "—";
      lines.push(`  - id=${it.id} | ${displayName} (${equip}, ${it.level ?? "?"})`);
    }
  }
  return lines.join("\n");
}

function buildPrompt(
  profile: Record<string, unknown>,
  shortlist: ShortlistEntry[],
): string {
  const fullName = profile.full_name as string | null;
  const nickname = (profile.nickname as string) || fullName?.split(" ")[0] || "campeón";
  const catalogBlock = shortlist.length > 0
    ? `\nCATÁLOGO DE EJERCICIOS DISPONIBLES — ELEGÍ SOLO DE ACÁ:\n${formatShortlist(shortlist)}\n\nREGLA DURA: cada ejercicio del plan DEBE existir en esta lista. En el JSON, exercise.catalog_id = el id exacto que ves arriba (ej "Barbell_Bench_Press"). exercise.name = el nombre en español tal cual aparece. NO inventes ejercicios. NO cambies el id. Si dudás, repetí uno que ya elegiste antes.\n`
    : "";

  return `
Sos un coach fitness profesional argentino. Generá un plan SEMANAL de entrenamiento y nutrición personalizado para esta persona, en español rioplatense (vos, sos, te conviene, etc).

IDIOMA — REGLA INNEGOCIABLE:
TODOS los strings del JSON (nombres de workouts, ejercicios, comidas, sugerencias, motivación, mensajes, notas, todo) deben estar 100% en ESPAÑOL usando SOLO el alfabeto latino (a-z, A-Z, tildes y ñ permitidas).
PROHIBIDO usar: chino (汉字), japonés (かな), coreano, árabe, cirílico, emojis, símbolos no-latinos. NADA. Si dudás en cómo se llama algo en español, usá un nombre genérico en español ("Tren superior", "Día de empuje", "Full body" en inglés está permitido SOLO para términos técnicos universales del fitness).
Ejemplos válidos: "Tren superior", "Push - Tren superior empuje", "Sentadilla con barra".
Ejemplos PROHIBIDOS: "全身健身计划", "上半身トレーニング", "Workout-1".

PERFIL:
- Apodo: ${nickname}
- Sexo: ${profile.sex ?? "no especificado"}
- Edad: ${profile.age ?? "?"}
- Peso: ${profile.weight_kg ?? "?"} kg
- Altura: ${profile.height_cm ?? "?"} cm
- Actividad diaria fuera del gym: ${profile.activity ?? "?"}
- Objetivo principal: ${profile.goal ?? "no especificado"}
- Lesiones / molestias: ${((profile.injuries as string[]) || []).join(", ") || "ninguna"}
- Notas sobre lesiones: ${profile.injuries_note || "sin notas adicionales"}
- Condiciones de salud: ${((profile.health_flags as string[]) || []).join(", ") || "ninguna"}
- Notas de salud: ${profile.health_note || "sin notas adicionales"}
- Alergias / restricciones alimentarias: ${((profile.allergies as string[]) || []).join(", ") || "ninguna"}
- Notas de alergias: ${profile.allergies_note || "sin notas adicionales"}
- Notas extra del usuario para el coach: ${profile.notes || "ninguna"}
- Lugar de entreno: ${profile.place ?? "no especificado"}
- Días por semana de entreno: ${profile.days_per_week ?? "?"}
- Tono deseado del coach: ${profile.coach_tone ?? "amigable"}
${catalogBlock}
REGLAS:
1. weekly_schedule: 7 días, "Lunes" a "Domingo". rest_day=true en los días sin entreno, contando ${profile.days_per_week} días con workout_id.
2. workouts: una entrada por cada tipo de día de entreno (ej: "Tren superior", "Tren inferior", "Full body"). El workout_id en weekly_schedule DEBE matchear un id de la lista workouts.
3. exercises: 6-10 por workout. CADA ejercicio debe venir del catálogo de arriba (catalog_id obligatorio). Si hay lesión declarada, EVITAR ejercicios que comprometan la zona — elegí variantes seguras del catálogo, no inventes.
4. alternatives: 2-3 opciones equivalentes por ejercicio. Las alternatives pueden ser nombres en español (no requieren catalog_id) pero ojalá también vengan del catálogo si es posible.
5. Coherencia entre split y ejercicios: si el workout se llama "Tren Superior", NO incluyas ejercicios de Cuádriceps/Glúteos/Isquiotibiales. Si es "Tren Inferior", NO incluyas Pectoral/Hombros/Dorsales. Mirá el músculo primario de cada ejercicio del catálogo antes de elegirlo.
6. nutrition.daily_calories: si goal="Bajar grasa" usar déficit 15-20%; "Mantenerme" usar mantenimiento; "Ganar músculo" usar superávit 10%. Base con Harris-Benedict.
7. protein_g: 1.6-2.0 g/kg para entrenamiento de fuerza.
8. meals: 4-5 comidas distribuidas: desayuno, almuerzo, merienda, cena (snack opcional).
9. coach.opening_message: 4-6 oraciones CORTAS e INDEPENDIENTES (máximo 15 palabras cada una), separadas por punto. Cada oración debe poder leerse sola como un tip diario rotativo. En el tono indicado, dirigiéndote a la persona POR EL APODO (${nickname}). Ejemplo válido: "Mirá ${nickname}, hoy a meterle parejo. Tu hombro lo respetamos, pero no es excusa. Comé bien y dormí ocho. El progreso se construye, no se inventa. Cada serie suma."
10. summary.motivation: una sola oración corta, realista, sin clichés.

RANGOS NUMÉRICOS OBLIGATORIOS — respetalos sí o sí:
- summary.weekly_workouts: entero 1-7 (coincide con días entrenando).
- summary.daily_calories y nutrition.daily_calories: entero 1000-5000.
- nutrition.protein_g: 30-400. nutrition.carbs_g: 50-700. nutrition.fats_g: 20-250.
- workouts.duration_min: 15-180. exercise.sets: 1-10. exercise.rest_seconds: 15-300.
- meals.calories: 50-2500.
Si te pasás del rango, el plan se descarta — usá números REALISTAS de coach, no cosas absurdas tipo 10000 o notación científica.

CRÍTICO: el output debe ser JSON válido respetando el responseSchema. NADA de markdown ni texto fuera del JSON.
`.trim();
}

async function fetchShortlist(
  ctx: GraphQLContext,
  profile: Record<string, unknown>,
): Promise<ShortlistEntry[]> {
  const place = (profile.place as string | null) ?? null;
  const { data, error } = await ctx.supabase.rpc("pick_exercise_shortlist", {
    p_place: place,
    p_level: null,
    p_per_muscle: 8,
  });
  if (error) {
    console.error("[fetchShortlist] error:", error.message);
    return [];
  }
  return (data ?? []) as ShortlistEntry[];
}

async function callGemini(
  profile: Record<string, unknown>,
  shortlist: ShortlistEntry[],
): Promise<unknown> {
  // Nombre histórico — en realidad delega en callLLM, que respeta
  // LLM_BASE_URL (LM Studio / Qwen local) y cae a Gemini solo si no
  // hay LLM_BASE_URL configurada.
  //
  // Temperature 0.2 (no 0.7): para esta tarea estructurada (JSON estricto +
  // elegir de un catálogo cerrado) queremos al modelo más obediente que
  // creativo. Reduce significativamente alucinaciones en modelos chicos
  // como Qwen 7B.
  const prompt = buildPrompt(profile, shortlist);
  return await callLLM({
    prompt,
    schema: planResponseSchema,
    temperature: 0.2,
    taskName: "weekly_plan",
  });
}


// ─── Red de seguridad contra alucinaciones del LLM ────────────────
//
// Aunque le pasemos la shortlist y bajemos temperature, Qwen 7B a veces
// devuelve ejercicios con catalog_id inventado o sin catalog_id. El plan
// queda con basura.
//
// sanitizeExercises hace una pasada final: para cada ejercicio del plan,
// verifica que catalog_id exista en la shortlist (single source of truth
// que ya filtramos por place del usuario). Si no existe, reemplaza el
// ejercicio por uno random del mismo muscle_group del catálogo. Si el
// muscle_group tampoco matchea, deja el ejercicio como está (best effort).
//
// Devuelve el plan saneado + un audit log con cuántos fueron reemplazados.

interface SanitizationAudit {
  totalExercises: number;
  replaced: number;
  details: Array<{
    workout: string;
    before: { name: string; catalog_id?: string | null };
    after: { name: string; catalog_id: string };
    reason: "missing_id" | "id_not_in_catalog";
  }>;
}

/**
 * Normaliza un string de músculo a una clave de comparación tolerante a
 * tildes/case. La shortlist usa "Pectoral", "Cuádriceps", "Glúteos"...
 * Qwen a veces devuelve "pectoral", "Cuadriceps", "Gluteos".
 */
function normalizeMuscle(s: string | null | undefined): string {
  if (!s) return "";
  return s
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .trim();
}

function sanitizeExercises(
  planData: unknown,
  shortlist: ShortlistEntry[],
): { planData: unknown; audit: SanitizationAudit } {
  const audit: SanitizationAudit = {
    totalExercises: 0,
    replaced: 0,
    details: [],
  };

  // Si no hay shortlist (place desconocido o RPC falló), no podemos validar
  // — devolvemos el plan tal cual y log.
  if (!shortlist || shortlist.length === 0) {
    console.warn("[sanitize] shortlist vacía, skip saneamiento");
    return { planData, audit };
  }

  // Index 1: catalog_id → ShortlistEntry (validación O(1)).
  const byId = new Map<string, ShortlistEntry>();
  for (const e of shortlist) byId.set(e.id, e);

  // Index 2: muscle_normalized → ShortlistEntry[] (para reemplazo random).
  const byMuscle = new Map<string, ShortlistEntry[]>();
  for (const e of shortlist) {
    const key = normalizeMuscle(e.primary_muscle);
    if (!byMuscle.has(key)) byMuscle.set(key, []);
    byMuscle.get(key)!.push(e);
  }

  const d = (planData as Record<string, unknown> | null) ?? {};
  const workouts = (d.workouts as Array<Record<string, unknown>>) ?? [];

  for (const w of workouts) {
    const workoutName = (w.name as string) ?? "?";
    const exercises = (w.exercises as Array<Record<string, unknown>>) ?? [];
    for (const ex of exercises) {
      audit.totalExercises++;
      const givenId = ex.catalog_id as string | undefined;
      const givenName = (ex.name as string) ?? "";
      const givenMuscle = (ex.muscle_group as string) ?? "";

      // Caso OK: catalog_id válido. No tocar.
      if (givenId && byId.has(givenId)) continue;

      // Necesitamos reemplazar. Buscamos por muscle_group.
      const muscleKey = normalizeMuscle(givenMuscle);
      const candidates = byMuscle.get(muscleKey);
      if (!candidates || candidates.length === 0) {
        // No podemos mapear el músculo a la shortlist. Dejamos el ejercicio
        // como está, pero limpiamos catalog_id para no engañar al cliente.
        console.warn(
          `[sanitize] sin match para muscle="${givenMuscle}" en workout="${workoutName}", ejercicio="${givenName}". Dejado sin catalog_id.`,
        );
        ex.catalog_id = null;
        continue;
      }

      // Elegimos uno random del catálogo del mismo músculo.
      const pick = candidates[Math.floor(Math.random() * candidates.length)];
      const reason: SanitizationAudit["details"][number]["reason"] =
        givenId ? "id_not_in_catalog" : "missing_id";

      audit.replaced++;
      audit.details.push({
        workout: workoutName,
        before: { name: givenName, catalog_id: givenId ?? null },
        after: { name: pick.spanish_name ?? pick.name, catalog_id: pick.id },
        reason,
      });

      ex.name = pick.spanish_name ?? pick.name;
      ex.catalog_id = pick.id;
      // muscle_group lo dejamos como vino — ya matcheaba la categoría que
      // usamos para reemplazar.
    }
  }

  if (audit.replaced > 0) {
    const pct = ((audit.replaced / audit.totalExercises) * 100).toFixed(0);
    console.log(
      `[sanitize] reemplazados ${audit.replaced}/${audit.totalExercises} ejercicios (${pct}%). Qwen está pifiando — revisar prompt si pasa de 30%.`,
    );
  } else {
    console.log(
      `[sanitize] OK — ${audit.totalExercises} ejercicios, ninguno necesitó reemplazo.`,
    );
  }

  return { planData: d, audit };
}


// ─── Resolvers ────────────────────────────────────────────────────
export const resolvers = {
  // Peso sugerido por ejercicio: algorítmico (sin Gemini).
  PlanExercise: {
    suggestedWeightKg: async (
      parent: {
        name: string;
        muscleGroup: string;
        suggestedWeightKg?: number | null;
      },
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      // Si el plan ya trae el valor (plan generado con el prompt antiguo), lo respetamos.
      if (
        parent.suggestedWeightKg !== null &&
        parent.suggestedWeightKg !== undefined &&
        parent.suggestedWeightKg > 0
      ) {
        return parent.suggestedWeightKg;
      }
      const profile = await getCachedProfile(ctx);
      if (!profile) return 0;
      const meta = await getCachedCatalogMeta(ctx, parent.name);
      return computeSuggestedWeight({
        exerciseName: parent.name,
        muscleGroup: parent.muscleGroup,
        bodyWeightKg: profile.weight_kg
          ? Number(profile.weight_kg)
          : null,
        sex: (profile.sex as string) ?? null,
        goal: (profile.goal as string) ?? null,
        catalogEquipment: meta?.equipment ?? null,
        catalogMechanic: meta?.mechanic ?? null,
      });
    },
  },

  // Campos derivados de PlanData — decisiones de "qué workout toca hoy",
  // "qué viene después", "estado de la semana" — todas server-side.
  // today y weekStatus cruzan con workout_sessions para reportar isCompleted.
  PlanData: {
    today: async (
      parent: MappedPlanData,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const date = parseClientDate(args.clientDate);
      const idx = mondayFirstIndex(date);
      const dayName = DAYS_ES_MONDAY_FIRST[idx];
      const entry = findScheduleEntry(parent.weeklySchedule, dayName);

      // Sessions de hoy (in_progress y completed).
      const { data: sessions } = await ctx.supabase
        .from("workout_sessions")
        .select("id, status")
        .eq("user_id", user.id)
        .eq("local_date", args.clientDate)
        .in("status", ["in_progress", "completed"]);

      const activeSessionId =
        (sessions ?? []).find((s) => s.status === "in_progress")?.id ?? null;
      const completedSessionId =
        (sessions ?? []).find((s) => s.status === "completed")?.id ?? null;

      if (!entry) {
        return {
          day: dayName,
          dayShort: DAYS_SHORT_MONDAY_FIRST[idx],
          dayIndex: idx,
          isRestDay: true,
          workout: null,
          notes: null,
          activeSessionId,
          completedSessionId,
        };
      }

      const workout = entry.restDay
        ? null
        : findWorkoutById(parent.workouts, entry.workoutId);

      return {
        day: dayName,
        dayShort: DAYS_SHORT_MONDAY_FIRST[idx],
        dayIndex: idx,
        isRestDay: entry.restDay,
        workout,
        notes: entry.notes,
        activeSessionId,
        completedSessionId,
      };
    },

    upcoming: (
      parent: MappedPlanData,
      args: { clientDate: string; limit?: number },
    ) => {
      const date = parseClientDate(args.clientDate);
      const todayIdx = mondayFirstIndex(date);
      const limit = args.limit ?? 2;
      const result: Array<{
        day: string;
        daysFromNow: number;
        workout: MappedPlanWorkout;
        notes: string | null;
      }> = [];

      for (let offset = 1; offset <= 7 && result.length < limit; offset++) {
        const checkIdx = (todayIdx + offset) % 7;
        const checkDay = DAYS_ES_MONDAY_FIRST[checkIdx];
        const entry = findScheduleEntry(parent.weeklySchedule, checkDay);
        if (!entry || entry.restDay) continue;
        const workout = findWorkoutById(parent.workouts, entry.workoutId);
        if (!workout) continue;
        result.push({
          day: checkDay,
          daysFromNow: offset,
          workout,
          notes: entry.notes,
        });
      }
      return result;
    },

    weekStatus: async (
      parent: MappedPlanData,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const date = parseClientDate(args.clientDate);
      const todayIdx = mondayFirstIndex(date);
      const { start, end } = weekRange(date);
      const startStr = formatDateISO(start);
      const endStr = formatDateISO(end);

      const { data: weekSessions } = await ctx.supabase
        .from("workout_sessions")
        .select("id, local_date")
        .eq("user_id", user.id)
        .eq("status", "completed")
        .gte("local_date", startStr)
        .lte("local_date", endStr);

      const sessionByDate: Record<string, string> = {};
      for (const s of weekSessions ?? []) {
        // Si hay varias completed el mismo día, gana la última insertada.
        sessionByDate[s.local_date as string] = s.id as string;
      }

      return DAYS_ES_MONDAY_FIRST.map((dayName, idx) => {
        const entry = findScheduleEntry(parent.weeklySchedule, dayName);
        const isRestDay = entry?.restDay ?? true;
        const workout = isRestDay
          ? null
          : findWorkoutById(parent.workouts, entry?.workoutId ?? null);
        const dayDateStr = formatDateISO(addDays(start, idx));
        const sessionId = sessionByDate[dayDateStr] ?? null;

        return {
          day: dayName,
          dayShort: DAYS_SHORT_MONDAY_FIRST[idx],
          dayIndex: idx,
          isRestDay,
          isToday: idx === todayIdx,
          isPast: idx < todayIdx,
          workout,
          isCompleted: sessionId !== null,
          sessionId,
        };
      });
    },
  },

  Query: {
    me: async (_root: unknown, _args: unknown, ctx: GraphQLContext) => {
      const user = requireUser(ctx);
      const profile = await fetchProfile(ctx, user.id);
      return {
        id: user.id,
        email: user.email ?? "",
        profile: mapProfileRow(profile),
      };
    },

    myPlan: async (_root: unknown, _args: unknown, ctx: GraphQLContext) => {
      const user = requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("plans")
        .select("*")
        .eq("user_id", user.id)
        .eq("status", "ready")
        .order("generated_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!data) return null;
      return mapPlanRow(data);
    },

    currentPlan: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const weekStart = mondayOfWeek(args.clientDate);

      // 1. Buscar el plan vigente para la semana.
      const { data, error } = await ctx.supabase
        .from("plans")
        .select("*")
        .eq("user_id", user.id)
        .eq("status", "ready")
        .eq("week_start_date", weekStart)
        .order("generated_at", { ascending: false })
        .limit(1)
        .maybeSingle();

      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }

      if (data) return mapPlanRow(data);

      // 2. Fallback: no hay plan para esta semana. Generar on-demand.
      //    Esto cubre: usuario nuevo, primera vez después de habilitar el cron,
      //    o cron caído. El usuario nunca se queda sin plan.
      const profile = await fetchProfile(ctx, user.id);
      const shortlist = await fetchShortlist(ctx, profile);

      try {
        const rawPlanData = await callGemini(profile, shortlist);
        const { planData, audit } = sanitizeExercises(rawPlanData, shortlist);
        const { data: row, error: insErr } = await ctx.supabase
          .from("plans")
          .insert({
            user_id: user.id,
            data: planData,
            status: "ready",
            week_start_date: weekStart,
            generation_source: "onboarding",
            generation_input: {
              shortlist_size: shortlist.length,
              sanitization: audit,
            },
          })
          .select()
          .single();
        if (insErr) {
          throw new GraphQLError(
            `No pude guardar el plan on-demand: ${insErr.message}`,
            { extensions: { code: "DB_ERROR" } },
          );
        }
        return mapPlanRow(row);
      } catch (e) {
        const msg = (e as Error).message;
        console.error("[currentPlan] on-demand fallback failed:", msg);
        throw new GraphQLError(`No pude generar el plan: ${msg}`, {
          extensions: { code: "PLAN_GENERATION_FAILED" },
        });
      }
    },

    myActiveSession: async (
      _root: unknown,
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .select("*, exercise_logs(*)")
        .eq("user_id", user.id)
        .eq("status", "in_progress")
        .order("started_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!data) return null;
      return mapSessionRow(data as SessionRow);
    },

    myHistory: async (
      _root: unknown,
      args: { limit?: number },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const limit = Math.min(Math.max(args.limit ?? 30, 1), 100);
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .select("*, exercise_logs(*)")
        .eq("user_id", user.id)
        .in("status", ["completed", "abandoned"])
        .order("started_at", { ascending: false })
        .limit(limit);
      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return (data ?? []).map((r) => mapSessionRow(r as SessionRow));
    },

    mySessionsBetween: async (
      _root: unknown,
      args: { startDate: string; endDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      // Validamos formato (parseClientDate lanza si está mal).
      parseClientDate(args.startDate);
      parseClientDate(args.endDate);
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .select("*, exercise_logs(*)")
        .eq("user_id", user.id)
        .gte("local_date", args.startDate)
        .lte("local_date", args.endDate)
        .order("local_date", { ascending: true });
      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return (data ?? []).map((r) => mapSessionRow(r as SessionRow));
    },

    session: async (
      _root: unknown,
      args: { id: string },
      ctx: GraphQLContext,
    ) => {
      requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .select("*, exercise_logs(*)")
        .eq("id", args.id)
        .maybeSingle();
      if (error) {
        throw new GraphQLError(`DB error: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!data) return null;
      return mapSessionRow(data as SessionRow);
    },

    mySessionStats: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const date = parseClientDate(args.clientDate);
      const { start, end } = weekRange(date);
      const startStr = formatDateISO(start);
      const endStr = formatDateISO(end);

      const [
        completedDatesRes,
        weekRowsRes,
        allRowsRes,
        planRowRes,
      ] = await Promise.all([
        ctx.supabase
          .from("workout_sessions")
          .select("local_date")
          .eq("user_id", user.id)
          .eq("status", "completed")
          .lte("local_date", args.clientDate)
          .order("local_date", { ascending: false })
          .limit(365),
        ctx.supabase
          .from("workout_sessions")
          .select("id, duration_seconds")
          .eq("user_id", user.id)
          .eq("status", "completed")
          .gte("local_date", startStr)
          .lte("local_date", endStr),
        ctx.supabase
          .from("workout_sessions")
          .select("duration_seconds", { count: "exact" })
          .eq("user_id", user.id)
          .eq("status", "completed"),
        ctx.supabase
          .from("plans")
          .select("data")
          .eq("user_id", user.id)
          .eq("status", "ready")
          .order("generated_at", { ascending: false })
          .limit(1)
          .maybeSingle(),
      ]);

      const completedDays = [
        ...new Set(
          (completedDatesRes.data ?? []).map((r) => r.local_date as string),
        ),
      ];
      const streak = computeStreak(completedDays, args.clientDate);

      const weekSessionIds =
        (weekRowsRes.data ?? []).map((s) => s.id as string);

      let thisWeekVolumeKg = 0;
      if (weekSessionIds.length > 0) {
        const { data: logs } = await ctx.supabase
          .from("exercise_logs")
          .select("reps, weight_kg")
          .in("session_id", weekSessionIds);
        for (const l of logs ?? []) {
          thisWeekVolumeKg += (l.reps as number) *
            Number(l.weight_kg ?? 0);
        }
      }

      let totalDurationSec = 0;
      for (const s of allRowsRes.data ?? []) {
        totalDurationSec += (s.duration_seconds as number | null) ?? 0;
      }

      // weekTotalPlanned: contar entradas no-rest del plan actual.
      let weekTotalPlanned = 0;
      const planData = planRowRes.data?.data as Record<string, unknown> | null;
      if (planData && Object.keys(planData).length > 0) {
        const mapped = mapPlanData(planData);
        weekTotalPlanned = (mapped.weeklySchedule as MappedPlanDay[])
          .filter((d) => !d.restDay).length;
      }

      return {
        streak,
        weekCompletedCount: (weekRowsRes.data ?? []).length,
        weekTotalPlanned,
        totalSessions: allRowsRes.count ?? 0,
        totalDurationMinutes: Math.round(totalDurationSec / 60),
        thisWeekVolumeKg: Math.round(thisWeekVolumeKg * 10) / 10,
      };
    },

    exerciseTechnique: async (
      _root: unknown,
      args: { workoutId: string; exerciseIndex: number },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const planWorkout = await fetchActivePlanWorkout(
        ctx,
        user.id,
        args.workoutId,
      );
      if (!planWorkout) {
        throw new GraphQLError(
          "No encontré ese workout en tu plan activo.",
          { extensions: { code: "WORKOUT_NOT_FOUND" } },
        );
      }
      const exercises = planWorkout.workout.exercises as PlanExerciseLite[];
      const ex = exercises[args.exerciseIndex];
      if (!ex) {
        throw new GraphQLError("Índice de ejercicio fuera de rango.", {
          extensions: { code: "EXERCISE_NOT_FOUND" },
        });
      }
      const exerciseName = ex.name;
      const muscleGroup = ex.muscleGroup ?? ex.muscle_group ?? "";
      const cacheKey = normalizeExerciseName(exerciseName);

      // 1. Lookup cache (exercise_techniques). Si existe, devolvemos.
      const { data: cached } = await ctx.supabase
        .from("exercise_techniques")
        .select("data")
        .eq("exercise_name", cacheKey)
        .maybeSingle();

      if (cached?.data) {
        const d = cached.data as Record<string, unknown>;
        return buildTechniqueResponse(ex, d);
      }

      // 2. Intentar match con catálogo por trigram similarity.
      const { data: catalogMatches } = await ctx.supabase.rpc(
        "match_exercise_in_catalog",
        { q: exerciseName, threshold: 0.35 },
      );
      const match = (catalogMatches as Array<Record<string, unknown>> | null)
        ?.[0];

      let resultData: Record<string, unknown>;
      let source: string;

      if (match) {
        source = "catalog";
        // Las traducciones ya están en la BD (script Google Translate + dicts).
        // Si no hay versión española, usamos el inglés como fallback gracioso.
        const spInstructions =
          ((match.spanish_instructions as string[] | null) ?? []);
        const spPrimaryMuscles =
          ((match.spanish_primary_muscles as string[] | null) ?? []);
        const spSecondaryMuscles =
          ((match.spanish_secondary_muscles as string[] | null) ?? []);
        const spEquipment = (match.spanish_equipment as string | null) ??
          (match.equipment as string | null);
        const spLevel = (match.spanish_level as string | null) ??
          (match.level as string | null);

        const stepsFinal = spInstructions.length > 0
          ? spInstructions
          : ((match.instructions as string[] | null) ?? []);
        const musclesFinal = [...spPrimaryMuscles, ...spSecondaryMuscles];
        const musclesFallback = [
          ...((match.primary_muscles as string[]) ?? []),
          ...((match.secondary_muscles as string[]) ?? []),
        ];

        // Gemini SOLO para warnings + coach_tip + video_search_query
        // (contenido nuevo que el catálogo no tiene).
        let coachExtras: {
          warnings: string[];
          coach_tip: string;
          video_search_query: string;
        };
        try {
          coachExtras = await callGeminiCoachExtras(exerciseName, muscleGroup);
        } catch (e) {
          console.error(
            "[coachExtras] failed, using fallbacks:",
            (e as Error).message,
          );
          // Si Gemini falla, devolvemos data sin cachear para reintentar luego.
          resultData = {
            steps: stepsFinal,
            warnings: [],
            muscles_worked: musclesFinal.length > 0
              ? musclesFinal
              : musclesFallback,
            equipment: spEquipment,
            level: spLevel,
            images: match.images ?? [],
            video_url: null,
            video_search_query: `${exerciseName} técnica`,
            coach_tip: "Concentrate en la técnica antes que el peso.",
            source,
          };
          return buildTechniqueResponse(ex, resultData);
        }

        resultData = {
          steps: stepsFinal,
          warnings: coachExtras.warnings,
          muscles_worked: musclesFinal.length > 0
            ? musclesFinal
            : musclesFallback,
          equipment: spEquipment,
          level: spLevel,
          images: match.images ?? [],
          video_url: null,
          video_search_query: coachExtras.video_search_query,
          coach_tip: coachExtras.coach_tip,
          catalog_id: match.id,
        };
      } else {
        // No match: Gemini full.
        source = "gemini";
        try {
          resultData = await callGeminiTechnique(exerciseName, muscleGroup);
        } catch (e) {
          throw new GraphQLError(
            `No pude generar la técnica: ${(e as Error).message}`,
            { extensions: { code: "GEMINI_ERROR" } },
          );
        }
        // coachTip extra
        try {
          const tip = await callGeminiCoachTip(exerciseName, muscleGroup);
          resultData.coach_tip = tip.coach_tip ?? "";
        } catch (_) {
          resultData.coach_tip =
            "Concentrate en la técnica antes que el peso.";
        }
        resultData.images = [];
      }

      resultData.source = source;

      // 3. Cachea.
      await ctx.supabase
        .from("exercise_techniques")
        .upsert(
          {
            exercise_name: cacheKey,
            data: resultData,
            source,
            updated_at: new Date().toISOString(),
          },
          { onConflict: "exercise_name" },
        );

      return buildTechniqueResponse(ex, resultData);
    },

    mealRecipe: async (
      _root: unknown,
      args: { suggestion: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const display = (args.suggestion ?? "").trim();
      if (display.length === 0) {
        throw new GraphQLError("suggestion vacío", {
          extensions: { code: "BAD_INPUT" },
        });
      }
      const key = normalizeSuggestion(display);

      // ─── 1. Cache por (user, suggestion) — el atajo más rápido ─────
      const { data: cached } = await ctx.supabase
        .from("meal_recipes")
        .select("data, suggestion_display, source")
        .eq("user_id", user.id)
        .eq("suggestion_key", key)
        .maybeSingle();

      if (cached?.data) {
        return buildMealRecipeResponse(
          (cached.suggestion_display as string) || display,
          cached.data as MealRecipeData,
          (cached.source as string) || "gemini",
        );
      }

      // ─── 2. Perfil para alergias y coach_tip personalizado ─────────
      const profile = await getCachedProfile(ctx);
      if (!profile) {
        throw new GraphQLError("No pude leer tu perfil", {
          extensions: { code: "PROFILE_MISSING" },
        });
      }

      const userAllergies = (profile.allergies as string[] | null) ?? [];
      const { knownAllergens, customTerms } = partitionUserAllergies(
        userAllergies,
      );

      // ─── 3. Match en el catálogo (filtrado por alergias) ───────────
      const { data: matches } = await ctx.supabase.rpc("match_recipe", {
        q: display,
        known_allergens: knownAllergens,
        custom_terms: customTerms,
        threshold: 0.2,
        max_results: 1,
      });

      let row: CatalogRow | null = null;
      let source: "catalog" | "spoonacular";

      const match = (matches as Array<{ id: string }> | null)?.[0];
      if (match) {
        // Hit en el catálogo: traemos la fila completa.
        const { data: fullRow, error: rowErr } = await ctx.supabase
          .from("recipes_catalog")
          .select("*")
          .eq("id", match.id)
          .maybeSingle();
        if (rowErr) {
          console.error("[mealRecipe] catalog fetch failed:", rowErr.message);
        }
        if (fullRow) {
          row = fullRow as unknown as CatalogRow;
          source = "catalog";
        }
      }

      // ─── 4. Miss → fetch desde Spoonacular (ingest) ────────────────
      if (!row) {
        try {
          row = await ingestSpoonacularRecipe(
            ctx,
            display,
            knownAllergens,
            customTerms,
          );
        } catch (e) {
          throw new GraphQLError(
            `No pude buscar la receta: ${(e as Error).message}`,
            { extensions: { code: "RECIPE_FETCH_ERROR" } },
          );
        }
        if (!row) {
          throw new GraphQLError(
            "No encontré una receta compatible con tus alergias para esa sugerencia.",
            { extensions: { code: "NO_COMPATIBLE_RECIPE" } },
          );
        }
        source = "spoonacular";
      }

      // ─── 5. Coach tip personalizado (LLM corto) ────────────────────
      let coachTip = "";
      try {
        coachTip = await generateCoachTipForRecipe({
          suggestion: display,
          recipeName: row.name_es ?? row.name_en,
          calories: row.calories_per_serving,
          proteinG: row.protein_g,
          profile,
        });
      } catch (e) {
        console.error(
          "[mealRecipe] coach tip failed, using empty:",
          (e as Error).message,
        );
      }

      const response = catalogRowToResponse(row, coachTip, source!);

      // ─── 6. Cache por (user, suggestion) para próxima vez ──────────
      const cacheData: MealRecipeData = {
        prep_minutes: response.prepMinutes,
        servings: response.servings,
        calories: response.calories,
        protein_g: response.proteinG,
        carbs_g: response.carbsG,
        fats_g: response.fatsG,
        ingredients: response.ingredients.map((i) => ({
          name: i.name,
          quantity: i.quantity,
        })),
        steps: response.steps,
        coach_tip: response.coachTip,
      };
      const { error: cacheErr } = await ctx.supabase
        .from("meal_recipes")
        .upsert(
          {
            user_id: user.id,
            suggestion_key: key,
            suggestion_display: display,
            data: cacheData,
            source: source!,
            updated_at: new Date().toISOString(),
          },
          { onConflict: "user_id,suggestion_key" },
        );
      if (cacheErr) {
        console.error("[mealRecipe] cache upsert failed:", cacheErr.message);
      }

      return response;
    },

    // ─── Lista de recetas del catálogo para una comida específica ────
    // No toca Spoonacular nunca: solo lee de recipes_catalog ya poblado
    // por el seed. Si el catálogo tiene poco de algún dish_type, devuelve
    // menos resultados — eso le señala al user que faltan ingestas.
    recipesForMeal: async (
      _root: unknown,
      args: {
        mealName: string;
        targetCalories: number;
        limit?: number;
      },
      ctx: GraphQLContext,
    ) => {
      requireUser(ctx);
      const limit = Math.min(Math.max(args.limit ?? 4, 1), 10);
      const target = Math.max(args.targetCalories, 50);
      const minKcal = Math.floor(target * 0.7);
      const maxKcal = Math.ceil(target * 1.4);

      // 1. Mapeo del nombre de comida del plan (en español) a dish_types
      //    de Spoonacular. Es laxo (overlap) para tolerar variantes de
      //    Gemini ("Snack Opcional", "Colación", "Almuerzo o Cena").
      const dishTypes = dishTypesForMealName(args.mealName);

      // 2. Profile para alergias.
      const profile = await getCachedProfile(ctx);
      const userAllergies =
        (profile?.allergies as string[] | null) ?? [];
      const { knownAllergens, customTerms } = partitionUserAllergies(
        userAllergies,
      );

      // 3. Trae candidatos del catálogo. Pedimos hasta 30 para tener margen
      //    al filtrar localmente por allergens custom.
      let q = ctx.supabase
        .from("recipes_catalog")
        .select(
          "id, name_es, name_en, calories_per_serving, protein_g, carbs_g, fats_g, ready_in_minutes, image_url, allergens, ingredient_blob",
        )
        .gte("calories_per_serving", minKcal)
        .lte("calories_per_serving", maxKcal)
        .limit(30);

      if (dishTypes.length > 0) {
        q = q.overlaps("dish_types", dishTypes);
      }

      const { data: rows, error } = await q;
      if (error) {
        throw new GraphQLError(`No pude leer el catálogo: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }

      // 4. Filtrado local por allergens conocidos + custom terms.
      type Row = {
        id: string;
        name_es: string | null;
        name_en: string;
        calories_per_serving: number;
        protein_g: number;
        carbs_g: number;
        fats_g: number;
        ready_in_minutes: number | null;
        image_url: string | null;
        allergens: string[];
        ingredient_blob: string;
      };
      const safe = (rows as Row[] ?? []).filter((r) => {
        if (
          knownAllergens.length > 0 &&
          r.allergens.some((a) => knownAllergens.includes(a as StandardAllergen))
        ) {
          return false;
        }
        const blob = (r.ingredient_blob ?? "").toLowerCase();
        for (const t of customTerms) {
          if (t.length >= 3 && blob.includes(t)) return false;
        }
        return true;
      });

      // 5. Orden por proximidad al target.
      safe.sort((a, b) =>
        Math.abs(a.calories_per_serving - target) -
        Math.abs(b.calories_per_serving - target)
      );

      return safe.slice(0, limit).map((r) => ({
        id: r.id,
        title: r.name_es ?? r.name_en,
        calories: r.calories_per_serving,
        proteinG: r.protein_g,
        carbsG: r.carbs_g,
        fatsG: r.fats_g,
        prepMinutes: r.ready_in_minutes ?? 20,
        imageUrl: r.image_url,
      }));
    },

    // ─── Receta completa por id estable del catálogo ───────────────
    // Lookup directo en DB + coach_tip personalizado (cacheado por user).
    // NUNCA toca Spoonacular.
    mealRecipeById: async (
      _root: unknown,
      args: { id: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const recipeId = args.id;

      // 1. Cache por (user, recipeId). Usamos el id como suggestion_key
      //    porque la columna ya existe y tiene el unique index correcto.
      const { data: cached } = await ctx.supabase
        .from("meal_recipes")
        .select("data, suggestion_display, source")
        .eq("user_id", user.id)
        .eq("suggestion_key", recipeId)
        .maybeSingle();

      if (cached?.data) {
        return {
          ...buildMealRecipeResponse(
            (cached.suggestion_display as string) || "Receta",
            cached.data as MealRecipeData,
            (cached.source as string) || "catalog",
          ),
          id: recipeId,
        };
      }

      // 2. Fetch del catálogo.
      const { data: rowData, error: rowErr } = await ctx.supabase
        .from("recipes_catalog")
        .select("*")
        .eq("id", recipeId)
        .maybeSingle();
      if (rowErr) {
        throw new GraphQLError(`DB error: ${rowErr.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!rowData) {
        throw new GraphQLError("Receta no encontrada en el catálogo.", {
          extensions: { code: "RECIPE_NOT_FOUND" },
        });
      }
      const row = rowData as unknown as CatalogRow;

      // 3. Perfil para personalizar el coach_tip.
      const profile = await getCachedProfile(ctx);
      if (!profile) {
        throw new GraphQLError("No pude leer tu perfil", {
          extensions: { code: "PROFILE_MISSING" },
        });
      }

      // 4. Coach tip (corto, ~2s).
      let coachTip = "";
      try {
        coachTip = await generateCoachTipForRecipe({
          suggestion: row.name_es ?? row.name_en,
          recipeName: row.name_es ?? row.name_en,
          calories: row.calories_per_serving,
          proteinG: row.protein_g,
          profile,
        });
      } catch (e) {
        console.error(
          "[mealRecipeById] coach tip failed:",
          (e as Error).message,
        );
      }

      const response = catalogRowToResponse(row, coachTip, "catalog");

      // 5. Cache por (user, recipeId).
      const cacheData: MealRecipeData = {
        prep_minutes: response.prepMinutes,
        servings: response.servings,
        calories: response.calories,
        protein_g: response.proteinG,
        carbs_g: response.carbsG,
        fats_g: response.fatsG,
        ingredients: response.ingredients.map((i) => ({
          name: i.name,
          quantity: i.quantity,
        })),
        steps: response.steps,
        coach_tip: response.coachTip,
      };
      const { error: cacheErr } = await ctx.supabase
        .from("meal_recipes")
        .upsert(
          {
            user_id: user.id,
            suggestion_key: recipeId,
            suggestion_display: row.name_es ?? row.name_en,
            data: cacheData,
            source: "catalog",
            updated_at: new Date().toISOString(),
          },
          { onConflict: "user_id,suggestion_key" },
        );
      if (cacheErr) {
        console.error(
          "[mealRecipeById] cache upsert failed:",
          cacheErr.message,
        );
      }

      return { ...response, id: recipeId };
    },

    mySavedRecipes: async (
      _root: unknown,
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      // PostgREST embedded resource: trae la receta del catálogo junto al saved.
      const { data, error } = await ctx.supabase
        .from("saved_recipes")
        .select(
          "recipe_id, created_at, recipes_catalog!inner(id, name_es, name_en, calories_per_serving, protein_g, carbs_g, fats_g, ready_in_minutes, image_url)",
        )
        .eq("user_id", user.id)
        .order("created_at", { ascending: false });

      if (error) {
        throw new GraphQLError(`No pude leer tus favoritos: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      interface CatalogJoinedRow {
        id: string;
        name_es: string | null;
        name_en: string;
        calories_per_serving: number;
        protein_g: number;
        carbs_g: number;
        fats_g: number;
        ready_in_minutes: number | null;
        image_url: string | null;
      }
      interface SavedJoin {
        // PostgREST puede devolver el embedded como objeto o array de 1
        // (depende del schema FK que infiera). Aceptamos ambos.
        recipes_catalog: CatalogJoinedRow | CatalogJoinedRow[];
      }
      return ((data ?? []) as unknown as SavedJoin[]).map((r) => {
        const cat = Array.isArray(r.recipes_catalog)
          ? r.recipes_catalog[0]
          : r.recipes_catalog;
        return {
          id: cat.id,
          title: cat.name_es ?? cat.name_en,
          calories: cat.calories_per_serving,
          proteinG: cat.protein_g,
          carbsG: cat.carbs_g,
          fatsG: cat.fats_g,
          prepMinutes: cat.ready_in_minutes ?? 20,
          imageUrl: cat.image_url,
        };
      });
    },

    // ─── Tip diario del coach ────────────────────────────────────
    // Cache lookup en daily_coach_tips; si miss, genera con Qwen usando
    // perfil + workout (o descanso) de hoy como contexto.
    dailyCoachTip: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate); // valida formato

      // 1. Cache lookup.
      const { data: cached } = await ctx.supabase
        .from("daily_coach_tips")
        .select("tip")
        .eq("user_id", user.id)
        .eq("local_date", args.clientDate)
        .maybeSingle();
      if (cached?.tip) return cached.tip as string;

      // 2. Perfil para contextualizar.
      const profile = await getCachedProfile(ctx);
      if (!profile) {
        throw new GraphQLError("No pude leer tu perfil", {
          extensions: { code: "PROFILE_MISSING" },
        });
      }

      // 3. Workout del día (o descanso) para enriquecer el prompt.
      const { data: planRow } = await ctx.supabase
        .from("plans")
        .select("data")
        .eq("user_id", user.id)
        .eq("status", "ready")
        .order("generated_at", { ascending: false })
        .limit(1)
        .maybeSingle();

      let todayDescriptor = "día de descanso";
      const planData = planRow?.data as Record<string, unknown> | null;
      if (planData && Object.keys(planData).length > 0) {
        const mapped = mapPlanData(planData);
        const date = parseClientDate(args.clientDate);
        const idx = mondayFirstIndex(date);
        const dayName = DAYS_ES_MONDAY_FIRST[idx];
        const entry = findScheduleEntry(
          mapped.weeklySchedule as MappedPlanDay[],
          dayName,
        );
        if (entry && !entry.restDay) {
          const w = findWorkoutById(
            mapped.workouts as MappedPlanWorkout[],
            entry.workoutId,
          );
          if (w) todayDescriptor = `entrenamiento "${w.name}" (${w.focus})`;
        }
      }

      // 4. Llamar al LLM.
      let tip: string;
      try {
        tip = await generateDailyCoachTip(profile, todayDescriptor);
      } catch (e) {
        throw new GraphQLError(
          `No pude generar el tip: ${(e as Error).message}`,
          { extensions: { code: "LLM_ERROR" } },
        );
      }

      // 5. Cachear. Best-effort.
      const { error: cacheErr } = await ctx.supabase
        .from("daily_coach_tips")
        .upsert(
          {
            user_id: user.id,
            local_date: args.clientDate,
            tip,
          },
          { onConflict: "user_id,local_date" },
        );
      if (cacheErr) {
        console.error("[dailyCoachTip] cache failed:", cacheErr.message);
      }

      return tip;
    },

    // ─── Confirmaciones de día de descanso ───────────────────────
    myRestConfirmations: async (
      _root: unknown,
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("rest_day_confirmations")
        .select("local_date")
        .eq("user_id", user.id);
      if (error) {
        throw new GraphQLError(
          `No pude leer las confirmaciones: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      return (data ?? []).map((r) => r.local_date as string);
    },

    // ─── todayNutrition: targets del plan + suma de meal_logs ────
    todayNutrition: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);
      return buildDayNutrition(ctx, user.id, args.clientDate);
    },

    // ─── recipesForRemaining: catálogo filtrado por lo que falta ──
    recipesForRemaining: async (
      _root: unknown,
      args: { clientDate: string; limit?: number },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);
      const limit = Math.min(Math.max(args.limit ?? 6, 1), 20);

      const day = await buildDayNutrition(ctx, user.id, args.clientDate);

      // Cuántas comidas le quedan por registrar al user (estimación simple:
      // plan tiene N meals, ya hay M logs → quedan N-M). Si por algún motivo
      // queda <=0 (ya cumplió o más), tratamos como 1 para no dividir por 0.
      const totalMeals = day.logs.length; // logs ya hechos
      const planMeals = day.planMealCount;
      const remainingMeals = Math.max(planMeals - totalMeals, 1);

      // kcal "ideales" por slot restante. Si ya cumplió el objetivo, pasa a
      // un rango bajo (snacks/picadas) para que igual haya algo que sugerir.
      const idealPerSlotKcal = day.caloriesRemaining > 0
        ? Math.round(day.caloriesRemaining / remainingMeals)
        : 200;

      const minKcal = Math.max(Math.floor(idealPerSlotKcal * 0.6), 80);
      const maxKcal = Math.ceil(idealPerSlotKcal * 1.4);

      // Profile para alergias.
      const profile = await getCachedProfile(ctx);
      const userAllergies =
        (profile?.allergies as string[] | null) ?? [];
      const { knownAllergens, customTerms } = partitionUserAllergies(
        userAllergies,
      );

      const { data: rows, error } = await ctx.supabase
        .from("recipes_catalog")
        .select(
          "id, name_es, name_en, calories_per_serving, protein_g, carbs_g, fats_g, ready_in_minutes, image_url, allergens, ingredient_blob",
        )
        .gte("calories_per_serving", minKcal)
        .lte("calories_per_serving", maxKcal)
        .limit(40);

      if (error) {
        throw new GraphQLError(`No pude leer el catálogo: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }

      type Row = {
        id: string;
        name_es: string | null;
        name_en: string;
        calories_per_serving: number;
        protein_g: number;
        carbs_g: number;
        fats_g: number;
        ready_in_minutes: number | null;
        image_url: string | null;
        allergens: string[];
        ingredient_blob: string;
      };

      const safe = (rows as Row[] ?? []).filter((r) => {
        if (
          knownAllergens.length > 0 &&
          r.allergens.some((a) =>
            knownAllergens.includes(a as StandardAllergen)
          )
        ) {
          return false;
        }
        const blob = (r.ingredient_blob ?? "").toLowerCase();
        for (const t of customTerms) {
          if (t.length >= 3 && blob.includes(t)) return false;
        }
        return true;
      });

      // No repetir recetas ya consumidas hoy.
      const consumedRecipeIds = new Set(
        day.logs.map((l) => l.recipeId).filter((x): x is string => !!x),
      );
      const fresh = safe.filter((r) => !consumedRecipeIds.has(r.id));

      // Ordenar por: (a) qué tan cerca está del ideal de kcal por slot, y
      // (b) en empate por proteína (más cerca del ideal de proteína por slot).
      const idealProteinPerSlot = day.proteinRemaining > 0
        ? Math.round(day.proteinRemaining / remainingMeals)
        : 15;
      fresh.sort((a, b) => {
        const aKcalDiff = Math.abs(a.calories_per_serving - idealPerSlotKcal);
        const bKcalDiff = Math.abs(b.calories_per_serving - idealPerSlotKcal);
        if (aKcalDiff !== bKcalDiff) return aKcalDiff - bKcalDiff;
        const aProtDiff = Math.abs(a.protein_g - idealProteinPerSlot);
        const bProtDiff = Math.abs(b.protein_g - idealProteinPerSlot);
        return aProtDiff - bProtDiff;
      });

      return fresh.slice(0, limit).map((r) => ({
        id: r.id,
        title: r.name_es ?? r.name_en,
        calories: r.calories_per_serving,
        proteinG: r.protein_g,
        carbsG: r.carbs_g,
        fatsG: r.fats_g,
        prepMinutes: r.ready_in_minutes ?? 20,
        imageUrl: r.image_url,
      }));
    },

    // ─── Coach IA: historial de mensajes ─────────────────────────
    myCoachMessages: async (
      _root: unknown,
      args: { limit?: number },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const limit = Math.min(Math.max(args.limit ?? 100, 1), 500);
      const { data, error } = await ctx.supabase
        .from("coach_chat_messages")
        .select("id, role, content, action_json, created_at")
        .eq("user_id", user.id)
        .order("created_at", { ascending: true })
        .limit(limit);
      if (error) {
        throw new GraphQLError(`No pude leer el chat: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return (data ?? []).map(mapCoachMessageRow);
    },
  },

  // ─── MealRecipe field resolvers ────────────────────────────────
  // `isSaved` se resuelve perezosamente: el resolver de Query devuelve la
  // receta sin tocar saved_recipes, y solo si el cliente pide el campo
  // hacemos la query extra. Cost: 1 query SQL por render del campo.
  MealRecipe: {
    isSaved: async (
      parent: { id?: string | null },
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      if (!ctx.user || !parent.id) return false;
      const { data } = await ctx.supabase
        .from("saved_recipes")
        .select("recipe_id")
        .eq("user_id", ctx.user.id)
        .eq("recipe_id", parent.id)
        .maybeSingle();
      return data !== null;
    },
  },

  Mutation: {
    updateOnboarding: async (
      _root: unknown,
      args: { input: OnboardingInput },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const patch = buildPatch(args.input);
      if (Object.keys(patch).length === 0) {
        const profile = await fetchProfile(ctx, user.id);
        return mapProfileRow(profile);
      }
      const { data, error } = await ctx.supabase
        .from("profiles")
        .update(patch)
        .eq("id", user.id)
        .select()
        .single();

      if (error) {
        throw new GraphQLError(`Update failed: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return mapProfileRow(data);
    },

    completeOnboarding: async (
      _root: unknown,
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("profiles")
        .update({ onboarding_completed: true })
        .eq("id", user.id)
        .select()
        .single();

      if (error) {
        throw new GraphQLError(`Complete failed: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return mapProfileRow(data);
    },

    generatePlan: async (
      _root: unknown,
      args: { targetWeekStart?: string | null; source?: string | null },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const profile = await fetchProfile(ctx, user.id);

      // Si vino targetWeekStart, validamos formato. Si no, queda null (plan
      // "onboarding" sin semana — compat con flujo viejo del cliente).
      let weekStart: string | null = null;
      if (args.targetWeekStart) {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(args.targetWeekStart)) {
          throw new GraphQLError(
            `targetWeekStart inválido: ${args.targetWeekStart}`,
            { extensions: { code: "BAD_INPUT" } },
          );
        }
        weekStart = args.targetWeekStart;
      }

      // source válido: 'onboarding' | 'manual_regen'. weekly_cron lo escribe
      // process_plan_jobs directamente, no este resolver.
      let source = args.source ?? "manual_regen";
      if (source !== "onboarding" && source !== "manual_regen") {
        source = "manual_regen";
      }

      const shortlist = await fetchShortlist(ctx, profile);

      try {
        const rawPlanData = await callGemini(profile, shortlist);
        const { planData, audit } = sanitizeExercises(rawPlanData, shortlist);

        const { data: row, error } = await ctx.supabase
          .from("plans")
          .insert({
            user_id: user.id,
            data: planData,
            status: "ready",
            week_start_date: weekStart,
            generation_source: source,
            generation_input: {
              shortlist_size: shortlist.length,
              sanitization: audit,
            },
          })
          .select()
          .single();

        if (error) {
          throw new GraphQLError(`No pude guardar el plan: ${error.message}`, {
            extensions: { code: "DB_ERROR" },
          });
        }
        return mapPlanRow(row);
      } catch (e) {
        const msg = (e as Error).message;
        console.error("[generatePlan] FAILED:", msg);
        // Recordamos el intento fallido (best-effort, no propagamos error del insert).
        const { error: failInsertErr } = await ctx.supabase.from("plans").insert({
          user_id: user.id,
          data: {},
          status: "error",
          error_message: msg,
          week_start_date: weekStart,
          generation_source: source,
        });
        if (failInsertErr) {
          console.error("[generatePlan] also failed to record error:", failInsertErr.message);
        }
        throw new GraphQLError(`No pude generar el plan: ${msg}`, {
          extensions: { code: "PLAN_GENERATION_FAILED" },
        });
      }
    },

    startSession: async (
      _root: unknown,
      args: { input: { workoutId: string; clientDate: string } },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { workoutId, clientDate } = args.input;
      parseClientDate(clientDate); // valida formato

      // Buscar el workout en el plan actual para snapshot de name/focus.
      const planWorkout = await fetchActivePlanWorkout(
        ctx,
        user.id,
        workoutId,
      );
      if (!planWorkout) {
        throw new GraphQLError(
          "No encontré ese workout en tu plan activo.",
          { extensions: { code: "WORKOUT_NOT_FOUND" } },
        );
      }

      // El unique index parcial impide tener dos in_progress. Si la inserción
      // falla por eso, devolvemos un error claro.
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .insert({
          user_id: user.id,
          plan_id: planWorkout.planId,
          workout_id: workoutId,
          workout_name: planWorkout.workout.name,
          workout_focus: planWorkout.workout.focus,
          local_date: clientDate,
          status: "in_progress",
        })
        .select("*, exercise_logs(*)")
        .single();

      if (error) {
        // 23505 = unique_violation (otra sesión in_progress existente).
        const isUniqueViolation = (error as { code?: string }).code === "23505";
        throw new GraphQLError(
          isUniqueViolation
            ? "Ya tenés una sesión en curso. Terminala o abandónala primero."
            : `No pude iniciar la sesión: ${error.message}`,
          {
            extensions: {
              code: isUniqueViolation ? "SESSION_ALREADY_ACTIVE" : "DB_ERROR",
            },
          },
        );
      }
      return mapSessionRow(data as SessionRow);
    },

    logSet: async (
      _root: unknown,
      args: {
        input: {
          sessionId: string;
          exerciseIndex: number;
          exerciseName: string;
          muscleGroup?: string | null;
          setNumber: number;
          reps: number;
          weightKg: number;
        };
      },
      ctx: GraphQLContext,
    ) => {
      requireUser(ctx);
      const i = args.input;

      // Upsert por (session_id, exercise_index, set_number).
      const { data, error } = await ctx.supabase
        .from("exercise_logs")
        .upsert(
          {
            session_id: i.sessionId,
            exercise_index: i.exerciseIndex,
            exercise_name: i.exerciseName,
            muscle_group: i.muscleGroup ?? null,
            set_number: i.setNumber,
            reps: i.reps,
            weight_kg: i.weightKg,
            logged_at: new Date().toISOString(),
          },
          { onConflict: "session_id,exercise_index,set_number" },
        )
        .select()
        .single();

      if (error) {
        throw new GraphQLError(
          `No pude registrar la serie: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      return mapLogRow(data as LogRow);
    },

    completeSession: async (
      _root: unknown,
      args: { sessionId: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      // Leemos started_at para calcular duración server-side.
      const { data: existing, error: readErr } = await ctx.supabase
        .from("workout_sessions")
        .select("started_at, status, user_id")
        .eq("id", args.sessionId)
        .maybeSingle();
      if (readErr || !existing) {
        throw new GraphQLError("Sesión no encontrada", {
          extensions: { code: "SESSION_NOT_FOUND" },
        });
      }
      if (existing.user_id !== user.id) {
        throw new GraphQLError("No autorizado", {
          extensions: { code: "FORBIDDEN" },
        });
      }
      if (existing.status !== "in_progress") {
        throw new GraphQLError(
          `La sesión ya está en estado '${existing.status}'`,
          { extensions: { code: "SESSION_NOT_ACTIVE" } },
        );
      }

      const startedMs = new Date(existing.started_at as string).getTime();
      const nowMs = Date.now();
      const durationSec = Math.max(
        0,
        Math.round((nowMs - startedMs) / 1000),
      );

      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .update({
          status: "completed",
          completed_at: new Date(nowMs).toISOString(),
          duration_seconds: durationSec,
        })
        .eq("id", args.sessionId)
        .select("*, exercise_logs(*)")
        .single();

      if (error) {
        throw new GraphQLError(
          `No pude cerrar la sesión: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      return mapSessionRow(data as SessionRow);
    },

    _adminTranslateExerciseCatalog: async (
      _root: unknown,
      args: { batchSize?: number },
      ctx: GraphQLContext,
    ) => {
      try {
        const isServiceRole = await checkServiceRole(ctx);
        if (!isServiceRole) {
          throw new GraphQLError("Solo service_role puede ejecutar esto", {
            extensions: { code: "FORBIDDEN" },
          });
        }
        const batchSize = Math.min(Math.max(args.batchSize ?? 100, 1), 200);

        const { data: rows, error: selErr } = await ctx.supabase
          .from("exercises_catalog")
          .select("id, name")
          .is("spanish_name", null)
          .limit(batchSize);

        if (selErr) {
          throw new GraphQLError(`DB select: ${selErr.message}`, {
            extensions: { code: "DB_ERROR" },
          });
        }
        const pending =
          (rows ?? []) as Array<{ id: string; name: string }>;
        if (pending.length === 0) {
          return { pendingBefore: 0, translated: 0, pendingAfter: 0 };
        }

        let translations: string[];
        try {
          translations = await translateBatch(pending.map((p) => p.name));
        } catch (e) {
          const msg = (e as Error).message;
          console.error("[translate] Gemini failed:", msg);
          throw new GraphQLError(`Gemini batch: ${msg}`, {
            extensions: { code: "GEMINI_ERROR" },
          });
        }

        let translated = 0;
        for (let i = 0; i < pending.length; i++) {
          const sp = translations[i];
          if (!sp || sp.length === 0) continue;
          const { error: updErr } = await ctx.supabase
            .from("exercises_catalog")
            .update({ spanish_name: sp })
            .eq("id", pending[i].id);
          if (!updErr) translated++;
          else console.error("[translate] update err:", updErr.message);
        }

        // Cuenta final aproximada (pending.length - translated + lo que ya había).
        return {
          pendingBefore: pending.length,
          translated,
          pendingAfter: pending.length - translated,
        };
      } catch (e) {
        const msg = (e as Error).message;
        console.error("[adminTranslate] CRASH:", msg);
        if (e instanceof GraphQLError) throw e;
        throw new GraphQLError(`Internal: ${msg}`, {
          extensions: { code: "INTERNAL" },
        });
      }
    },

    abandonSession: async (
      _root: unknown,
      args: { sessionId: string },
      ctx: GraphQLContext,
    ) => {
      requireUser(ctx);
      const { data, error } = await ctx.supabase
        .from("workout_sessions")
        .update({
          status: "abandoned",
          completed_at: new Date().toISOString(),
        })
        .eq("id", args.sessionId)
        .eq("status", "in_progress")
        .select("*, exercise_logs(*)")
        .maybeSingle();
      if (error) {
        throw new GraphQLError(
          `No pude abandonar la sesión: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      if (!data) {
        throw new GraphQLError(
          "Sesión no encontrada o ya cerrada",
          { extensions: { code: "SESSION_NOT_FOUND" } },
        );
      }
      return mapSessionRow(data as SessionRow);
    },

    // ─── Favoritos ─────────────────────────────────────────────
    // Idempotentes: re-save no falla, unsave de algo no guardado tampoco.
    saveRecipe: async (
      _root: unknown,
      args: { recipeId: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { error } = await ctx.supabase
        .from("saved_recipes")
        .upsert(
          { user_id: user.id, recipe_id: args.recipeId },
          { onConflict: "user_id,recipe_id" },
        );
      if (error) {
        // FK violation = recipe_id no existe en catalog.
        if ((error as { code?: string }).code === "23503") {
          throw new GraphQLError("La receta no existe en el catálogo.", {
            extensions: { code: "RECIPE_NOT_FOUND" },
          });
        }
        throw new GraphQLError(`No pude guardar: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return true;
    },

    unsaveRecipe: async (
      _root: unknown,
      args: { recipeId: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { error } = await ctx.supabase
        .from("saved_recipes")
        .delete()
        .eq("user_id", user.id)
        .eq("recipe_id", args.recipeId);
      if (error) {
        throw new GraphQLError(`No pude quitar: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return true;
    },

    // ─── Confirmar / desconfirmar descanso ───────────────────────
    confirmRestDay: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate); // valida formato
      // ignoreDuplicates ⇒ ON CONFLICT DO NOTHING. La fila es solo un marker
      // de presencia (PK compuesta user_id+local_date); no necesitamos UPDATE,
      // y así evitamos pedir una policy UPDATE en la tabla.
      const { error } = await ctx.supabase
        .from("rest_day_confirmations")
        .upsert(
          { user_id: user.id, local_date: args.clientDate },
          { onConflict: "user_id,local_date", ignoreDuplicates: true },
        );
      if (error) {
        throw new GraphQLError(
          `No pude confirmar el descanso: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      return true;
    },

    unconfirmRestDay: async (
      _root: unknown,
      args: { clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);
      const { error } = await ctx.supabase
        .from("rest_day_confirmations")
        .delete()
        .eq("user_id", user.id)
        .eq("local_date", args.clientDate);
      if (error) {
        throw new GraphQLError(
          `No pude deshacer la confirmación: ${error.message}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }
      return true;
    },

    // ─── Meal logging: registrar / borrar comida consumida ──────
    logMeal: async (
      _root: unknown,
      args: { clientDate: string; recipeId: string; mealName?: string | null },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);

      // 1. Snapshot de la receta del catálogo.
      const { data: rec, error: recErr } = await ctx.supabase
        .from("recipes_catalog")
        .select(
          "id, name_es, name_en, calories_per_serving, protein_g, carbs_g, fats_g",
        )
        .eq("id", args.recipeId)
        .maybeSingle();
      if (recErr) {
        throw new GraphQLError(`DB error: ${recErr.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!rec) {
        throw new GraphQLError("Receta no encontrada en el catálogo.", {
          extensions: { code: "RECIPE_NOT_FOUND" },
        });
      }

      // 2. Insert del log.
      const { data: inserted, error: insErr } = await ctx.supabase
        .from("meal_logs")
        .insert({
          user_id: user.id,
          local_date: args.clientDate,
          recipe_id: rec.id,
          recipe_name: (rec.name_es ?? rec.name_en) as string,
          meal_name: args.mealName ?? null,
          calories: rec.calories_per_serving as number,
          protein_g: rec.protein_g as number,
          carbs_g: rec.carbs_g as number,
          fats_g: rec.fats_g as number,
        })
        .select(
          "id, recipe_id, recipe_name, meal_name, calories, protein_g, carbs_g, fats_g, logged_at",
        )
        .single();
      if (insErr || !inserted) {
        throw new GraphQLError(
          `No pude registrar la comida: ${insErr?.message ?? "unknown"}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }

      return mapMealLogRow(inserted as MealLogRow);
    },

    removeMealLog: async (
      _root: unknown,
      args: { id: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { error } = await ctx.supabase
        .from("meal_logs")
        .delete()
        .eq("user_id", user.id)
        .eq("id", args.id);
      if (error) {
        throw new GraphQLError(`No pude borrar el log: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return true;
    },

    // ─── Análisis de comida por foto (Gemini Vision) ────────────
    // Recibe la imagen en base64, la manda al modelo multimodal y devuelve la
    // estimación. NO persiste la foto ni el resultado: el cliente la revisa y
    // luego registra con logCustomMeal. Toda la "decisión" (qué comida, qué
    // macros) la toma el backend; el cliente solo transporta la foto.
    analyzeMealPhoto: async (
      _root: unknown,
      args: { imageBase64: string; mimeType?: string | null },
      ctx: GraphQLContext,
    ) => {
      requireUser(ctx);

      // Acepta tanto base64 crudo como un data URI completo (defensa).
      const base64 = stripDataUri((args.imageBase64 ?? "").trim());
      if (base64.length === 0) {
        throw new GraphQLError("La foto está vacía.", {
          extensions: { code: "BAD_INPUT" },
        });
      }
      // Tope de tamaño: ~10 MB de base64 (~7.5 MB binarios). El cliente ya
      // comprime, así que esto es solo un guardarraíl de costo/abuso.
      if (base64.length > 10_000_000) {
        throw new GraphQLError(
          "La foto es demasiado grande. Probá con una más liviana.",
          { extensions: { code: "IMAGE_TOO_LARGE" } },
        );
      }
      const mimeType = normalizeImageMime(args.mimeType);

      let result: Record<string, unknown>;
      try {
        result = await callLLM({
          prompt: buildMealPhotoPrompt(),
          schema: MEAL_ANALYSIS_SCHEMA,
          images: [{ mimeType, base64 }],
          temperature: 0.2,
          taskName: "meal_photo_analysis",
        });
      } catch (e) {
        console.error("[analyzeMealPhoto] LLM failed:", (e as Error).message);
        throw new GraphQLError(
          "No pude analizar la foto. Probá de nuevo o cargá la comida a mano.",
          { extensions: { code: "ANALYSIS_FAILED" } },
        );
      }

      return mapMealAnalysis(result);
    },

    // ─── Registro de comida ad-hoc (foto / manual / libre) ──────
    // Inserta en meal_logs con recipe_id NULL. Reusa la misma tabla que
    // logMeal — la diferencia es que acá los macros vienen del cliente
    // (ya revisados por el usuario) en vez de un snapshot del catálogo.
    logCustomMeal: async (
      _root: unknown,
      args: {
        clientDate: string;
        name: string;
        mealName?: string | null;
        calories: number;
        proteinG: number;
        carbsG: number;
        fatsG: number;
      },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);

      const name = (args.name ?? "").trim();
      if (name.length === 0) {
        throw new GraphQLError("El nombre de la comida no puede estar vacío.", {
          extensions: { code: "INVALID_INPUT" },
        });
      }
      const clampInt = (v: number) => Math.max(0, Math.round(Number(v) || 0));

      const { data: inserted, error: insErr } = await ctx.supabase
        .from("meal_logs")
        .insert({
          user_id: user.id,
          local_date: args.clientDate,
          recipe_id: null,
          recipe_name: name,
          meal_name: args.mealName?.trim() || null,
          calories: clampInt(args.calories),
          protein_g: clampInt(args.proteinG),
          carbs_g: clampInt(args.carbsG),
          fats_g: clampInt(args.fatsG),
        })
        .select(
          "id, recipe_id, recipe_name, meal_name, calories, protein_g, carbs_g, fats_g, logged_at",
        )
        .single();
      if (insErr || !inserted) {
        throw new GraphQLError(
          `No pude registrar la comida: ${insErr?.message ?? "unknown"}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }

      return mapMealLogRow(inserted as MealLogRow);
    },

    // ─── Coach IA chat: enviar / aplicar acción / borrar ────────
    sendCoachMessage: async (
      _root: unknown,
      args: { clientDate: string; content: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);

      const trimmed = args.content.trim();
      if (trimmed.length === 0) {
        throw new GraphQLError("El mensaje no puede estar vacío.", {
          extensions: { code: "INVALID_INPUT" },
        });
      }

      // 1. Persistir el mensaje del usuario.
      const { data: userMsg, error: userErr } = await ctx.supabase
        .from("coach_chat_messages")
        .insert({
          user_id: user.id,
          role: "user",
          content: trimmed,
        })
        .select("id, role, content, action_json, created_at")
        .single();
      if (userErr || !userMsg) {
        throw new GraphQLError(
          `No pude guardar tu mensaje: ${userErr?.message ?? "unknown"}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }

      // 2. Contexto para la IA: perfil + plan + workout de hoy + historial.
      const profile = await getCachedProfile(ctx);
      const { data: planRow } = await ctx.supabase
        .from("plans")
        .select("data")
        .eq("user_id", user.id)
        .eq("status", "ready")
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      const planData = planRow?.data as Record<string, unknown> | null;

      // Recientes 20 mensajes (incluye el que acabamos de insertar).
      const { data: histRows } = await ctx.supabase
        .from("coach_chat_messages")
        .select("role, content")
        .eq("user_id", user.id)
        .order("created_at", { ascending: false })
        .limit(20);
      const history =
        ((histRows ?? []) as { role: string; content: string }[]).reverse();

      // 3. Build prompt + schema y llamar a la IA.
      const aiResult = await runCoachChat({
        profile,
        planData,
        history,
      });

      // 4. Persistir respuesta del assistant + action.
      const { data: assistantMsg, error: aErr } = await ctx.supabase
        .from("coach_chat_messages")
        .insert({
          user_id: user.id,
          role: "assistant",
          content: aiResult.reply,
          action_json: aiResult.action,
        })
        .select("id, role, content, action_json, created_at")
        .single();
      if (aErr || !assistantMsg) {
        throw new GraphQLError(
          `No pude guardar la respuesta: ${aErr?.message ?? "unknown"}`,
          { extensions: { code: "DB_ERROR" } },
        );
      }

      return mapCoachMessageRow(assistantMsg);
    },

    applyCoachAction: async (
      _root: unknown,
      args: { messageId: string; clientDate: string },
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      parseClientDate(args.clientDate);

      // Verificar que el mensaje sea del user y tenga action.
      const { data: msg, error: msgErr } = await ctx.supabase
        .from("coach_chat_messages")
        .select("id, action_json, role")
        .eq("user_id", user.id)
        .eq("id", args.messageId)
        .maybeSingle();
      if (msgErr) {
        throw new GraphQLError(`DB: ${msgErr.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      if (!msg || msg.role !== "assistant" || !msg.action_json) {
        throw new GraphQLError("El mensaje no propone una acción aplicable.", {
          extensions: { code: "NO_ACTION" },
        });
      }
      const action = msg.action_json as {
        type?: string;
        summary?: string;
        details?: string | null;
      };
      if (!action.type || !action.summary) {
        throw new GraphQLError("La acción no tiene tipo o resumen.", {
          extensions: { code: "INVALID_ACTION" },
        });
      }

      // Upsert workout_adjustments para HOY.
      const { error: upErr } = await ctx.supabase
        .from("workout_adjustments")
        .upsert(
          {
            user_id: user.id,
            local_date: args.clientDate,
            action_type: action.type,
            summary: action.summary,
            details: action.details ?? null,
            source_message_id: msg.id,
          },
          { onConflict: "user_id,local_date" },
        );
      if (upErr) {
        throw new GraphQLError(`No pude aplicar: ${upErr.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return true;
    },

    clearCoachChat: async (
      _root: unknown,
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      const user = requireUser(ctx);
      const { error } = await ctx.supabase
        .from("coach_chat_messages")
        .delete()
        .eq("user_id", user.id);
      if (error) {
        throw new GraphQLError(`No pude borrar el chat: ${error.message}`, {
          extensions: { code: "DB_ERROR" },
        });
      }
      return true;
    },
  },
  // ─── CoachMessage field resolvers ──────────────────────────────
  CoachMessage: {
    action: (parent: { action?: unknown; actionRaw?: unknown }) => {
      // Cuando viene del mapper la propiedad ya es { type, summary, details }
      // o null. Lo dejamos pasar como está.
      return parent.action ?? null;
    },
  },
  CoachAction: {
    isApplied: async (
      parent: { sourceMessageId?: string | null; type?: string },
      _args: unknown,
      ctx: GraphQLContext,
    ) => {
      if (!ctx.user) return false;
      const msgId = parent.sourceMessageId;
      if (!msgId) return false;
      const { data } = await ctx.supabase
        .from("workout_adjustments")
        .select("user_id")
        .eq("user_id", ctx.user.id)
        .eq("source_message_id", msgId)
        .maybeSingle();
      return !!data;
    },
  },
};

// ─── Helpers para meal logging ────────────────────────────────────────

interface MealLogRow {
  id: string;
  recipe_id: string | null;
  recipe_name: string;
  meal_name: string | null;
  calories: number;
  protein_g: number;
  carbs_g: number;
  fats_g: number;
  logged_at: string;
}

function mapMealLogRow(r: MealLogRow) {
  return {
    id: r.id,
    recipeId: r.recipe_id,
    recipeName: r.recipe_name,
    mealName: r.meal_name,
    calories: r.calories,
    proteinG: r.protein_g,
    carbsG: r.carbs_g,
    fatsG: r.fats_g,
    loggedAt: r.logged_at,
  };
}

// ─── Helpers para análisis de comida por foto ─────────────────────────

const ALLOWED_IMAGE_MIME = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
]);

/** Quita el prefijo `data:<mime>;base64,` si el cliente lo manda incluido. */
function stripDataUri(s: string): string {
  const m = s.match(/^data:[^;]+;base64,(.*)$/s);
  return m ? m[1] : s;
}

/** Normaliza el MIME a uno soportado por el modelo; default JPEG. */
function normalizeImageMime(raw: string | null | undefined): string {
  const m = (raw ?? "").trim().toLowerCase();
  return ALLOWED_IMAGE_MIME.has(m) ? m : "image/jpeg";
}

interface MealAnalysisRaw {
  is_food?: boolean;
  dish_name?: string;
  portion_description?: string;
  confidence?: string;
  calories?: number;
  protein_g?: number;
  carbs_g?: number;
  fats_g?: number;
  components?: Array<{ name?: string; quantity?: string; calories?: number }>;
}

/**
 * Mapea la respuesta cruda del LLM al shape de GraphQL `MealAnalysis`,
 * saneando: clamp a >=0, enum de confianza en UPPER, componentes sin nombre
 * descartados. Si is_food=false fuerza macros en 0 (coherencia).
 */
function mapMealAnalysis(raw: Record<string, unknown>) {
  const r = raw as MealAnalysisRaw;
  const isFood = r.is_food === true;
  const clampInt = (v: unknown) => Math.max(0, Math.round(Number(v) || 0));

  const confRaw = String(r.confidence ?? "media").toLowerCase();
  const confidence = confRaw === "alta"
    ? "ALTA"
    : confRaw === "baja"
    ? "BAJA"
    : "MEDIA";

  const dishName = String(r.dish_name ?? "").trim() ||
    (isFood ? "Comida" : "No reconocí comida");

  const components = (Array.isArray(r.components) ? r.components : [])
    .map((c) => ({
      name: String(c?.name ?? "").trim(),
      quantity: String(c?.quantity ?? "").trim(),
      calories: clampInt(c?.calories),
    }))
    .filter((c) => c.name.length > 0)
    .slice(0, 6);

  return {
    isFood,
    dishName,
    portionDescription: String(r.portion_description ?? "").trim(),
    confidence,
    calories: isFood ? clampInt(r.calories) : 0,
    proteinG: isFood ? clampInt(r.protein_g) : 0,
    carbsG: isFood ? clampInt(r.carbs_g) : 0,
    fatsG: isFood ? clampInt(r.fats_g) : 0,
    components: isFood ? components : [],
  };
}

interface DayNutritionResult {
  date: string;
  caloriesConsumed: number;
  caloriesTarget: number;
  caloriesRemaining: number;
  proteinConsumed: number;
  proteinTarget: number;
  proteinRemaining: number;
  carbsConsumed: number;
  carbsTarget: number;
  carbsRemaining: number;
  fatsConsumed: number;
  fatsTarget: number;
  fatsRemaining: number;
  logs: ReturnType<typeof mapMealLogRow>[];
  /** Extra: cantidad de meals del plan; se usa en recipesForRemaining. */
  planMealCount: number;
}

async function buildDayNutrition(
  ctx: GraphQLContext,
  userId: string,
  clientDate: string,
): Promise<DayNutritionResult> {
  // 1. Targets del plan (la fuente de verdad).
  const { data: planRow } = await ctx.supabase
    .from("plans")
    .select("data")
    .eq("user_id", userId)
    .eq("status", "ready")
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  // IMPORTANTE: el plan en DB usa snake_case (daily_calories, protein_g,
  // carbs_g, fats_g). Los OTROS resolvers (plans.ts, etc.) hacen el mapeo
  // a camelCase antes de exponerlo. Acá leemos directamente de la JSONB,
  // así que debemos usar los nombres snake_case crudos.
  const nutrition = (planRow?.data as
    | { nutrition?: {
        daily_calories?: number;
        protein_g?: number;
        carbs_g?: number;
        fats_g?: number;
        meals?: { name: string }[];
      } }
    | null)?.nutrition;

  const caloriesTarget = nutrition?.daily_calories ?? 0;
  const proteinTarget = nutrition?.protein_g ?? 0;
  const carbsTarget = nutrition?.carbs_g ?? 0;
  const fatsTarget = nutrition?.fats_g ?? 0;
  const planMealCount = nutrition?.meals?.length ?? 4;

  // 2. Logs del día.
  const { data: rows, error } = await ctx.supabase
    .from("meal_logs")
    .select(
      "id, recipe_id, recipe_name, meal_name, calories, protein_g, carbs_g, fats_g, logged_at",
    )
    .eq("user_id", userId)
    .eq("local_date", clientDate)
    .order("logged_at", { ascending: false });

  if (error) {
    throw new GraphQLError(`No pude leer los logs: ${error.message}`, {
      extensions: { code: "DB_ERROR" },
    });
  }

  const logs = (rows as MealLogRow[] ?? []).map(mapMealLogRow);

  // 3. Sumas.
  let caloriesConsumed = 0;
  let proteinConsumed = 0;
  let carbsConsumed = 0;
  let fatsConsumed = 0;
  for (const l of logs) {
    caloriesConsumed += l.calories;
    proteinConsumed += l.proteinG;
    carbsConsumed += l.carbsG;
    fatsConsumed += l.fatsG;
  }

  return {
    date: clientDate,
    caloriesConsumed,
    caloriesTarget,
    caloriesRemaining: Math.max(caloriesTarget - caloriesConsumed, 0),
    proteinConsumed,
    proteinTarget,
    proteinRemaining: Math.max(proteinTarget - proteinConsumed, 0),
    carbsConsumed,
    carbsTarget,
    carbsRemaining: Math.max(carbsTarget - carbsConsumed, 0),
    fatsConsumed,
    fatsTarget,
    fatsRemaining: Math.max(fatsTarget - fatsConsumed, 0),
    logs,
    planMealCount,
  };
}

// ─── Helpers de Coach IA chat ─────────────────────────────────────────

interface CoachMessageRow {
  id: string;
  role: string;
  content: string;
  action_json: unknown | null;
  created_at: string;
}

function mapCoachMessageRow(r: CoachMessageRow) {
  let action: {
    type: string;
    summary: string;
    details: string | null;
    sourceMessageId: string;
  } | null = null;
  if (r.role === "assistant" && r.action_json) {
    const a = r.action_json as {
      type?: string;
      summary?: string;
      details?: string | null;
    };
    if (a.type && a.summary) {
      action = {
        type: a.type,
        summary: a.summary,
        details: a.details ?? null,
        sourceMessageId: r.id,
      };
    }
  }
  return {
    id: r.id,
    role: r.role,
    content: r.content,
    createdAt: r.created_at,
    action,
  };
}

interface CoachChatInput {
  profile: Record<string, unknown> | null;
  planData: Record<string, unknown> | null;
  history: { role: string; content: string }[];
}

interface CoachChatOutput {
  reply: string;
  action: {
    type: string;
    summary: string;
    details?: string | null;
  } | null;
}

/**
 * Llama a Qwen con el contexto del usuario (perfil + plan + workout de hoy)
 * y todo el historial reciente del chat. El modelo responde con JSON:
 *   { reply: string, action: { type, summary, details } | null }
 * `action` aparece solo si el user pide un ajuste al entreno.
 */
async function runCoachChat(input: CoachChatInput): Promise<CoachChatOutput> {
  const profile = input.profile ?? {};
  const planData = input.planData ?? {};
  const summary = (planData as { summary?: Record<string, unknown> }).summary ??
    {};
  const nutrition =
    (planData as { nutrition?: Record<string, unknown> }).nutrition ?? {};
  const weeklySchedule =
    (planData as { weeklySchedule?: unknown[] }).weeklySchedule ?? [];
  const workouts = (planData as { workouts?: unknown[] }).workouts ?? [];

  const profileBrief = [
    `nickname: ${profile.nickname ?? profile.full_name ?? "atleta"}`,
    `sexo: ${profile.sex ?? "?"}`,
    `edad: ${profile.age ?? "?"}`,
    `peso_kg: ${profile.weight_kg ?? "?"}`,
    `altura_cm: ${profile.height_cm ?? "?"}`,
    `actividad: ${profile.activity ?? "?"}`,
    `lugar: ${profile.place ?? "?"}`,
    `dias_por_semana: ${profile.days_per_week ?? "?"}`,
    `objetivo: ${profile.goal ?? "?"}`,
    `alergias: ${JSON.stringify(profile.allergies ?? [])}`,
    `lesiones: ${JSON.stringify(profile.injuries ?? [])}`,
    `tono_coach: ${profile.coach_tone ?? "directo"}`,
  ].join("\n");

  const planBrief = [
    `headline: ${summary.headline ?? "?"}`,
    `kcal_diarias: ${nutrition.daily_calories ?? "?"}`,
    `proteina_g: ${nutrition.protein_g ?? "?"}`,
    `entrenos_planeados: ${
      Array.isArray(weeklySchedule)
        ? (weeklySchedule as { rest_day?: boolean }[]).filter((d) =>
          !d.rest_day
        ).length
        : "?"
    }`,
    `workouts_disponibles: ${
      Array.isArray(workouts)
        ? (workouts as { name?: string }[]).map((w) => w.name).filter(
          Boolean,
        ).join(", ")
        : "?"
    }`,
  ].join("\n");

  // Construcción del prompt de chat: instrucciones + contexto + transcript +
  // pedido de JSON. La última fila del historial es el mensaje del user que
  // hay que responder.
  const transcript = input.history
    .map((m) => `${m.role.toUpperCase()}: ${m.content}`)
    .join("\n");

  const prompt = `
Sos "Coach IA" de Arena, una app de fitness y nutrición. Hablás en español
rioplatense (vos, tranqui, directo). Sos práctico, breve y honesto: no
inventás datos del usuario, no recomendás suplementos sin contexto, no das
diagnósticos médicos.

## CONTEXTO LIMITADO — IMPORTANTE
Solo respondés sobre estos temas:
- Entrenamiento, ejercicios, técnica de fuerza, cardio, descanso.
- Nutrición, macros, calorías, recetas, suplementación básica.
- Sueño, recuperación, lesiones (a nivel general, no diagnóstico).
- Motivación y hábitos relacionados al fitness.

Si el usuario pregunta cosas FUERA de este contexto (clima, política,
programación, otras apps, código, chistes random, ayuda con tareas no fit,
etc), redirigilo amablemente. Ejemplo:
"Eso está fuera de mi alcance — soy tu coach de Arena. ¿Querés que repasemos
tu plan de hoy o cómo te sentís?"

NO improvises respuestas fuera de fitness aunque el usuario insista. Mantenete
en tu rol siempre.

# Quién es el usuario
${profileBrief}

# Su plan actual
${planBrief}

# Conversación hasta ahora (la última línea es el mensaje a responder)
${transcript}

# Tu respuesta
Devolvé un JSON con dos campos OBLIGATORIOS:
- "reply": tu mensaje al usuario en texto plano, máximo 4 oraciones.
- "action": un OBJETO con tres campos string:
    - "type": tipo de acción ("adjust_workout" | "reduce_volume" | "extra_rest"
      | "swap_exercise") O string vacío "" si no hay acción.
    - "summary": una línea corta para el botón Aplicar (max 60 chars), O "".
    - "details": qué cambiar exactamente, varias líneas si hace falta, O "".

REGLA: completá los 3 campos de action SOLO cuando el usuario pide AJUSTAR el
entreno de hoy (recortar tiempo, dolor en alguna parte, bajar intensidad,
cambiar un ejercicio, etc). En cualquier OTRO caso (saludo, conversación
general, pregunta de info, pregunta off-topic) devolvé los 3 campos como
string vacío "".

No inventes ejercicios que no estén en la lista de workouts del plan. Si te
falta info para una recomendación segura, pedila en el reply en vez de
asumir.
`.trim();

  // Schema simplificado: action siempre objeto con 3 strings (vacíos si no
  // hay acción). LM Studio rechaza type:["string","null"] y type:"null" en
  // anyOf, así que evitamos cualquier nullable.
  const schema = {
    type: "object",
    properties: {
      reply: { type: "string", minLength: 1 },
      action: {
        type: "object",
        properties: {
          type: { type: "string" },
          summary: { type: "string" },
          details: { type: "string" },
        },
        required: ["type", "summary", "details"],
        additionalProperties: false,
      },
    },
    required: ["reply", "action"],
    additionalProperties: false,
  };

  const result = await callLLM({
    prompt,
    schema,
    temperature: 0.6,
    taskName: "coach_chat",
  });

  const reply = (result.reply as string | undefined)?.trim() ?? "";
  if (!reply) {
    throw new Error("LLM devolvió reply vacío");
  }
  // El schema obliga a que action venga siempre como objeto con type/summary/
  // details strings. Si están vacíos, lo tratamos como "sin acción" (null).
  const rawAction = result.action as
    | {
      type?: string;
      summary?: string;
      details?: string;
    }
    | undefined;
  const actionType = rawAction?.type?.trim() ?? "";
  const actionSummary = rawAction?.summary?.trim() ?? "";
  const actionDetails = rawAction?.details?.trim() ?? "";
  const action = (actionType.length > 0 && actionSummary.length > 0)
    ? {
      type: actionType,
      summary: actionSummary,
      details: actionDetails.length > 0 ? actionDetails : null,
    }
    : null;

  return { reply, action };
}
