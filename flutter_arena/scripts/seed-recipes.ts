// Seed batch del catálogo de recetas.
//
// Hace ~7 búsquedas en Spoonacular para cubrir diversidad de comidas
// (desayunos, almuerzos, cenas, snacks, vegetariano, etc.) — total
// estimado: ~120-130 puntos del free tier diario.
//
// Por cada receta:
//   1. Spoonacular detail (1 punto)
//   2. Detecta alergenos (TS local, gratis)
//   3. Traduce con Qwen via LM Studio (gratis, ~3-10s)
//   4. Upsert a recipes_catalog usando service_role (bypassea RLS)
//
// Uso:
//   cd flutter_arena
//   deno run --allow-net --allow-env --env-file=supabase/functions/.env.local \
//     scripts/seed-recipes.ts
//
// Variables de entorno requeridas (todas en supabase/functions/.env.local):
//   - SPOONACULAR_API_KEY
//   - LLM_BASE_URL  (ej: http://localhost:1234/v1)
//   - LLM_MODEL     (ej: qwen2.5-7b-instruct)
//   - SUPABASE_URL
//   - SUPABASE_SERVICE_ROLE_KEY  ← nuevo, copiar del dashboard

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  combineAllergens,
  detectAllergensFromText,
} from "../supabase/functions/graphql/allergens.ts";
import {
  extractIngredients,
  extractMacros,
  extractSteps,
  fetchRecipeDetail,
  ingredientsBlob,
  lastKnownQuota,
  searchRecipes,
  type SearchOptions,
} from "../supabase/functions/graphql/spoonacular.ts";
import {
  ingredientsBlobEs,
  translateRecipe,
} from "../supabase/functions/graphql/translation.ts";

// ─── Config ────────────────────────────────────────────────────────

interface SearchBatch {
  label: string;
  opts: SearchOptions;
}

/**
 * Búsquedas diversas para cubrir el espectro de un plan típico.
 * Costo de cada search: 1 punto + 0.01 × cantidad de hits returned.
 * Costo de cada detail call (en el loop): 1 punto.
 *
 * Total estimado: 7 × 1 + 110 × 1 = ~117 puntos. Deja margen sobre los 150.
 */
const SEARCH_BATCHES: SearchBatch[] = [
  { label: "breakfast", opts: { type: "breakfast", number: 15 } },
  { label: "main-veggie", opts: { type: "main course", diet: "vegetarian", number: 15 } },
  { label: "main-meat", opts: { type: "main course", number: 20 } },
  { label: "salad", opts: { type: "salad", number: 15 } },
  { label: "soup", opts: { type: "soup", number: 10 } },
  { label: "snack", opts: { type: "snack", number: 15 } },
  { label: "side-dish", opts: { type: "side dish", number: 10 } },
  { label: "appetizer", opts: { type: "appetizer", number: 10 } },
];

// Puntos de Spoonacular que estimamos ya gastados antes de correr el seed
// (tests con curl, intentos del user). Conservador.
const POINTS_ALREADY_USED_ESTIMATE = 10;
const POINTS_BUDGET = 150 - POINTS_ALREADY_USED_ESTIMATE;

// ─── Helpers ───────────────────────────────────────────────────────

function requireEnv(name: string): string {
  const v = Deno.env.get(name);
  if (!v) {
    console.error(`❌ Falta env var ${name}`);
    Deno.exit(1);
  }
  return v;
}

function pad(n: number, w: number): string {
  return String(n).padStart(w, " ");
}

// ─── Main ──────────────────────────────────────────────────────────

async function main() {
  const supabaseUrl = requireEnv("SUPABASE_URL");
  const serviceKey = requireEnv("SUPABASE_SERVICE_ROLE_KEY");
  requireEnv("SPOONACULAR_API_KEY");
  requireEnv("LLM_BASE_URL");

  const supabase = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Verificamos cuántas recetas hay ya en el catálogo (para evitar volver a
  // pedir y traducir lo que ya tenemos). Spoonacular devuelve mismos IDs
  // entre búsquedas si los queries se solapan — vamos a deduplicar.
  const { data: existing, error: existingErr } = await supabase
    .from("recipes_catalog")
    .select("source_id")
    .eq("source", "spoonacular");
  if (existingErr) {
    console.error("❌ Error consultando existentes:", existingErr.message);
    Deno.exit(1);
  }
  const alreadyHave = new Set(
    (existing ?? []).map((r) => String(r.source_id)),
  );
  console.log(`📦 Catálogo actual: ${alreadyHave.size} recetas de Spoonacular.\n`);

  // 1. Hacer todos los searches y juntar IDs únicos.
  let pointsUsed = 0;
  const allIds = new Map<number, string>(); // id → label (de qué search vino)

  for (const batch of SEARCH_BATCHES) {
    if (pointsUsed >= POINTS_BUDGET) {
      console.log(`⏸  Se acabó el budget de puntos antes del search "${batch.label}".`);
      break;
    }
    try {
      const hits = await searchRecipes(batch.opts);
      const cost = 1 + (hits.length * 0.01);
      pointsUsed += cost;
      console.log(
        `🔎 [${batch.label.padEnd(12)}] ${pad(hits.length, 3)} hits (~${cost.toFixed(2)} pts; total: ${pointsUsed.toFixed(1)}/${POINTS_BUDGET})`,
      );
      for (const hit of hits) {
        if (!allIds.has(hit.id) && !alreadyHave.has(String(hit.id))) {
          allIds.set(hit.id, batch.label);
        }
      }
    } catch (e) {
      console.error(`❌ Search "${batch.label}" falló:`, (e as Error).message);
    }
  }

  console.log(`\n📋 ${allIds.size} IDs únicos para ingestar.\n`);

  // 2. Por cada ID: detail + detectar allergens + traducir + upsert.
  // Cortamos cuando Spoonacular reporta que nos quedan <2 puntos disponibles
  // (su header X-API-Quota-Left es la verdad — el estimador local mentía).
  let ok = 0;
  let skipped = 0;
  let failed = 0;
  let i = 0;
  for (const [id, label] of allIds) {
    i++;
    if (lastKnownQuota && lastKnownQuota.left < 2) {
      console.log(
        `⏸  Quota Spoonacular casi agotada (used=${lastKnownQuota.used}, left=${lastKnownQuota.left}). Corto en ${i - 1} recetas.`,
      );
      break;
    }
    const remainingBudget = POINTS_BUDGET - pointsUsed;
    if (remainingBudget < 1) {
      console.log(`⏸  Budget estimado agotado tras ${i - 1} recetas.`);
      break;
    }

    const prefix = `[${pad(i, 3)}/${pad(allIds.size, 3)} ${label.padEnd(12)}]`;

    try {
      // Detail (1 punto).
      const detail = await fetchRecipeDetail(id);
      pointsUsed += 1;

      const ingredientsEn = extractIngredients(detail);
      const stepsEn = extractSteps(detail);
      const blobEn = ingredientsBlob(detail);

      if (ingredientsEn.length === 0 || stepsEn.length === 0) {
        console.log(`${prefix} ⊘ "${detail.title}" — sin ingredientes/pasos, skip.`);
        skipped++;
        continue;
      }

      // Detectar alergenos.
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

      // Traducción manual posterior: este seed solo ingesta EN.
      // El usuario (Claude) traduce en chat con un segundo pass
      // sobre las filas `name_es IS NULL`.
      const translation:
        | Awaited<ReturnType<typeof translateRecipe>>
        | null = null;

      const macros = extractMacros(detail);

      const { error } = await supabase
        .from("recipes_catalog")
        .upsert({
          id: `spoonacular:${detail.id}`,
          source: "spoonacular",
          source_id: String(detail.id),
          name_en: detail.title,
          ingredients_en: ingredientsEn,
          steps_en: stepsEn,
          ingredients_blob_en: blobEn,
          name_es: translation?.name_es ?? null,
          ingredients_es: translation?.ingredients_es ?? null,
          steps_es: translation?.steps_es ?? null,
          ingredients_blob_es: translation?.ingredients_es
            ? ingredientsBlobEs(translation.ingredients_es)
            : "",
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
        }, { onConflict: "id" });

      if (error) {
        console.error(`${prefix} ✗ upsert "${detail.title}": ${error.message}`);
        failed++;
      } else {
        const allergensStr = allergens.length > 0
          ? ` [${allergens.join(",")}]`
          : "";
        const esStatus = translation ? "ES✓" : "EN-only";
        console.log(
          `${prefix} ✓ ${pad(macros.calories, 4)} kcal · ${esStatus} · "${translation?.name_es ?? detail.title}"${allergensStr}`,
        );
        ok++;
      }
    } catch (e) {
      console.error(`${prefix} ✗ ${id}: ${(e as Error).message.slice(0, 100)}`);
      failed++;
    }
  }

  console.log(`\n📊 Resumen final:`);
  console.log(`   ✓ ${ok} recetas ingestadas (con o sin traducción)`);
  console.log(`   ⊘ ${skipped} skipped (sin ingredientes/pasos)`);
  console.log(`   ✗ ${failed} fallidas`);
  console.log(`   ~${pointsUsed.toFixed(1)} puntos estimados consumidos.`);
  if (lastKnownQuota) {
    console.log(
      `   Spoonacular reporta: used=${lastKnownQuota.used} · left=${lastKnownQuota.left}`,
    );
  }
}

main().catch((e) => {
  console.error("💥 Fatal:", e);
  Deno.exit(1);
});
