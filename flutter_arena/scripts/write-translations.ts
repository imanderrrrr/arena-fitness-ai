// Toma un JSON con traducciones ES (formato:
//   [{ id, name_es, ingredients_es: [{original, amount, unit, name}, ...],
//      steps_es: [string, ...] }, ...]
// ) y las escribe en `recipes_catalog`.
//
// Uso:
//   deno run --allow-net --allow-env --allow-read \
//     --env-file=supabase/functions/.env.local \
//     scripts/write-translations.ts /tmp/translations.json

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface IngredientEs {
  original: string;
  amount: number;
  unit: string;
  name: string;
}

interface TranslationRow {
  id: string;
  name_es: string;
  ingredients_es: IngredientEs[];
  steps_es: string[];
}

function ingredientsBlobEs(ings: IngredientEs[]): string {
  return ings.map((i) => i.original).join(" ").toLowerCase();
}

const path = Deno.args[0];
if (!path) {
  console.error("❌ Pasá la ruta del JSON como primer arg.");
  Deno.exit(1);
}

const raw = await Deno.readTextFile(path);
const translations = JSON.parse(raw) as TranslationRow[];

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const supabase = createClient(supabaseUrl, serviceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

let ok = 0;
let failed = 0;
for (const t of translations) {
  const { error } = await supabase
    .from("recipes_catalog")
    .update({
      name_es: t.name_es,
      ingredients_es: t.ingredients_es,
      steps_es: t.steps_es,
      ingredients_blob_es: ingredientsBlobEs(t.ingredients_es),
    })
    .eq("id", t.id);
  if (error) {
    console.error(`✗ ${t.id}: ${error.message}`);
    failed++;
  } else {
    console.log(`✓ ${t.id} → "${t.name_es}"`);
    ok++;
  }
}

console.log(`\n📊 ${ok} OK · ${failed} fail · ${translations.length} total`);
