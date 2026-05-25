// Re-traduce todas las recetas del catálogo con el prompt nuevo de Qwen
// (que divide los pasos largos en sub-pasos).
//
// NO toca Spoonacular (no gasta puntos). Solo LM Studio local + un UPDATE
// por receta usando service_role.
//
// Uso (desde flutter_arena/):
//   deno run --allow-net --allow-env --env-file=supabase/functions/.env.local \
//     scripts/retranslate-recipes.ts

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import type { IngredientLite } from "../supabase/functions/graphql/spoonacular.ts";
import {
  ingredientsBlobEs,
  translateRecipe,
} from "../supabase/functions/graphql/translation.ts";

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

async function main() {
  const supabaseUrl = requireEnv("SUPABASE_URL");
  const serviceKey = requireEnv("SUPABASE_SERVICE_ROLE_KEY");
  requireEnv("LLM_BASE_URL");

  const supabase = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Traemos TODAS las recetas (no filtramos por name_es null porque queremos
  // re-traducir las que tienen el prompt viejo también).
  const { data: rows, error } = await supabase
    .from("recipes_catalog")
    .select(
      "id, name_en, ingredients_en, steps_en, name_es",
    )
    .order("created_at", { ascending: true });

  if (error) {
    console.error("❌ Error consultando catálogo:", error.message);
    Deno.exit(1);
  }

  const recipes = (rows ?? []) as Array<{
    id: string;
    name_en: string;
    ingredients_en: IngredientLite[];
    steps_en: string[];
    name_es: string | null;
  }>;

  console.log(`📋 ${recipes.length} recetas para re-traducir.\n`);

  let ok = 0;
  let failed = 0;
  let i = 0;
  for (const r of recipes) {
    i++;
    const prefix = `[${pad(i, 3)}/${pad(recipes.length, 3)}]`;
    const wasTranslated = r.name_es !== null;

    try {
      const t = await translateRecipe(r.name_en, r.ingredients_en, r.steps_en);
      const { error: upErr } = await supabase
        .from("recipes_catalog")
        .update({
          name_es: t.name_es,
          ingredients_es: t.ingredients_es,
          steps_es: t.steps_es,
          ingredients_blob_es: ingredientsBlobEs(t.ingredients_es),
        })
        .eq("id", r.id);

      if (upErr) {
        console.error(`${prefix} ✗ update "${r.name_en}": ${upErr.message}`);
        failed++;
      } else {
        const tag = wasTranslated ? "RE-TR" : "NEW  ";
        console.log(
          `${prefix} ✓ ${tag} ${r.steps_en.length} EN → ${t.steps_es.length} ES pasos · "${t.name_es}"`,
        );
        ok++;
      }
    } catch (e) {
      console.error(`${prefix} ✗ "${r.name_en}": ${(e as Error).message.slice(0, 120)}`);
      failed++;
    }
  }

  console.log(`\n📊 Resumen:`);
  console.log(`   ✓ ${ok} re-traducidas`);
  console.log(`   ✗ ${failed} fallidas (mantienen versión anterior)`);
}

main().catch((e) => {
  console.error("💥 Fatal:", e);
  Deno.exit(1);
});
