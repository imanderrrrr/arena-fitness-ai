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
const nut = (data?.data as { nutrition?: Record<string, unknown> })?.nutrition;
console.log("nutrition keys:", nut ? Object.keys(nut) : "(no nutrition)");
console.log("dailyCalories:", nut?.dailyCalories, "type:", typeof nut?.dailyCalories);
console.log("proteinG:", nut?.proteinG, "type:", typeof nut?.proteinG);
console.log("user:", data?.user_id);
