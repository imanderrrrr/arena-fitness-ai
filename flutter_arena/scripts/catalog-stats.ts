// Stats rápidos del catálogo: total, con/sin ES.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const total = await supabase
  .from("recipes_catalog")
  .select("id", { count: "exact", head: true });
const withEs = await supabase
  .from("recipes_catalog")
  .select("id", { count: "exact", head: true })
  .not("name_es", "is", null);
const enOnly = await supabase
  .from("recipes_catalog")
  .select("id", { count: "exact", head: true })
  .is("name_es", null);

console.log(`Total catálogo:   ${total.count}`);
console.log(`Con name_es:      ${withEs.count}`);
console.log(`EN-only restante: ${enOnly.count}`);
