import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const today = new Date().toISOString().slice(0, 10);
const { data: users } = await supabase
  .from("plans")
  .select("user_id")
  .eq("status", "ready")
  .order("created_at", { ascending: false })
  .limit(1)
  .single();

const userId = users?.user_id;
console.log(`user: ${userId}`);
console.log(`local_date filter: ${today}`);
console.log();

// Logs sin filtrar por fecha (todos del user)
const { data: all } = await supabase
  .from("meal_logs")
  .select("recipe_name, calories, protein_g, carbs_g, fats_g, local_date, logged_at")
  .eq("user_id", userId)
  .order("logged_at", { ascending: false });

console.log(`Todos los logs (${all?.length}):`);
for (const l of all ?? []) {
  console.log(`  ${l.local_date} ${l.calories}kcal ${l.protein_g}p ${l.carbs_g}c ${l.fats_g}f  "${l.recipe_name}"`);
}

console.log();
const todayLogs = (all ?? []).filter((l) => l.local_date === today);
let kcal = 0, p = 0, c = 0, f = 0;
for (const l of todayLogs) { kcal += l.calories; p += l.protein_g; c += l.carbs_g; f += l.fats_g; }
console.log(`Sumas para HOY (${today}):`);
console.log(`  kcal=${kcal} p=${p} c=${c} f=${f}`);
