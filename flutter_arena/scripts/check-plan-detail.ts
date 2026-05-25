import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);
const { data } = await supabase
  .from("plans")
  .select("user_id, status, data")
  .eq("status", "ready")
  .order("created_at", { ascending: false })
  .limit(1)
  .single();

const planData = data?.data as Record<string, unknown>;
const nut = planData?.nutrition as Record<string, unknown>;
console.log("Full nutrition object:");
console.log(JSON.stringify(nut, null, 2));
console.log();
console.log("daily_calories:", nut?.daily_calories, typeof nut?.daily_calories);
console.log("protein_g:", nut?.protein_g, typeof nut?.protein_g);
console.log("Calculation test:");
const target = (nut?.daily_calories as number) ?? 0;
console.log("  target:", target);
console.log("  if consumed=261, remaining =", Math.max(target - 261, 0));
