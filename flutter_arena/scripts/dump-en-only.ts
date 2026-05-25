// Dump de recetas en `recipes_catalog` que están EN-only (name_es IS NULL)
// a un archivo JSON, listo para traducir manualmente y volver a importar.
//
// Uso:
//   cd flutter_arena
//   deno run --allow-net --allow-env --allow-write \
//     --env-file=supabase/functions/.env.local \
//     scripts/dump-en-only.ts > /tmp/en_only.json

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const supabase = createClient(supabaseUrl, serviceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const { data, error } = await supabase
  .from("recipes_catalog")
  .select("id, name_en, ingredients_en, steps_en")
  .is("name_es", null)
  .order("id");

if (error) {
  console.error("❌", error.message);
  Deno.exit(1);
}

console.log(JSON.stringify(data, null, 2));
