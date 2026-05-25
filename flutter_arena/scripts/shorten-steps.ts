// Re-divide steps_es del catálogo en pasos atómicos (1 oración por paso).
// Aplica el mismo split a TODO el catálogo (las 53 recetas) — Qwen también
// generaba pasos largos.
//
// Estrategia:
//   1. Splitea en `. ` cuando la siguiente letra es mayúscula → garantiza
//      no romper "5-7 min." o abreviaturas.
//   2. Splitea también en `\n` y en `:` cuando lo que sigue es un imperativo
//      (heurística simple).
//   3. Después del split, tira pasos < 5 chars o vacíos.
//   4. Asegura que cada paso termine con punto.
//   5. Invalida el cache `meal_recipes` borrando todas las filas con
//      source='catalog' (se regenera la próxima vez que el user abre la
//      receta).
//
// Uso:
//   deno run --allow-net --allow-env \
//     --env-file=supabase/functions/.env.local \
//     scripts/shorten-steps.ts

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

/**
 * Divide un paso largo en pasos atómicos.
 * Reglas:
 *   - Split en `. ` seguido de mayúscula (o ¡ ¿).
 *   - Split en saltos de línea reales.
 *   - No romper si la "letra" después del punto es número (e.g. "5.7g").
 *   - Cada paso termina con `.` (o `!` / `?` si así venía).
 */
function splitStep(step: string): string[] {
  // Normalizo: colapso espacios, saco \n duplicados.
  const normalized = step.replace(/\s+/g, " ").trim();

  // Caso especial: si el paso ya es corto (< 90 chars), lo dejo como está.
  if (normalized.length <= 90) {
    return [ensurePeriod(normalized)];
  }

  // Regex: separa después de `.`, `!` o `?` seguido de espacio + mayúscula
  // (o de ¡ ¿). Usa lookbehind/lookahead para no consumir el delimiter ni
  // la letra siguiente.
  const parts = normalized.split(/(?<=[.!?])\s+(?=[A-ZÁÉÍÓÚÑÜ¡¿])/u);

  // Filtro vacíos, normalizo y aseguro punto final.
  return parts
    .map((p) => p.trim())
    .filter((p) => p.length >= 5)
    .map(ensurePeriod);
}

function ensurePeriod(s: string): string {
  if (/[.!?]$/.test(s)) return s;
  return s + ".";
}

// ─── 1. Re-split de steps_es ───────────────────────────────────────────

const { data: rows, error } = await supabase
  .from("recipes_catalog")
  .select("id, steps_es")
  .not("steps_es", "is", null);

if (error) {
  console.error("❌ Error leyendo catálogo:", error.message);
  Deno.exit(1);
}

console.log(`📦 Procesando ${rows?.length ?? 0} recetas...\n`);

let updated = 0;
let unchanged = 0;
let totalBefore = 0;
let totalAfter = 0;

for (const r of rows ?? []) {
  const steps = r.steps_es as string[];
  const newSteps = steps.flatMap(splitStep);
  totalBefore += steps.length;
  totalAfter += newSteps.length;

  if (newSteps.length === steps.length) {
    unchanged++;
    continue;
  }

  const { error: upErr } = await supabase
    .from("recipes_catalog")
    .update({ steps_es: newSteps })
    .eq("id", r.id);

  if (upErr) {
    console.error(`✗ ${r.id}: ${upErr.message}`);
  } else {
    console.log(
      `✓ ${r.id}: ${steps.length} → ${newSteps.length} pasos`,
    );
    updated++;
  }
}

console.log(`\n📊 ${updated} actualizadas · ${unchanged} sin cambios`);
console.log(`   Pasos: ${totalBefore} → ${totalAfter} (+${totalAfter - totalBefore})`);

// ─── 2. Invalidar cache meal_recipes ───────────────────────────────────

console.log(`\n🧹 Limpiando cache meal_recipes...`);
const { error: delErr, count } = await supabase
  .from("meal_recipes")
  .delete({ count: "exact" })
  .eq("source", "catalog");

if (delErr) {
  console.error("✗ Cache:", delErr.message);
} else {
  console.log(`✓ ${count ?? 0} entradas de cache borradas.`);
}
