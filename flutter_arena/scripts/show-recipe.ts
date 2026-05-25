import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const id = Deno.args[0];
const { data } = await supabase
  .from("recipes_catalog")
  .select("id, name_es, steps_es")
  .eq("id", id)
  .single();

console.log(`📋 ${data?.name_es}`);
console.log();
(data?.steps_es as string[])?.forEach((s, i) => {
  console.log(`${i + 1}. ${s}`);
});
