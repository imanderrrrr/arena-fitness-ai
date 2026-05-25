// Limpia toda la tabla `meal_recipes` (cache per-user de recetas) para
// forzar que se regenere desde `recipes_catalog` en español + con los
// pasos ya cortos.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const { error, count } = await supabase
  .from("meal_recipes")
  .delete({ count: "exact" })
  .not("user_id", "is", null); // delete all

if (error) {
  console.error("✗", error.message);
  Deno.exit(1);
}
console.log(`✓ ${count ?? 0} entradas de cache borradas.`);
