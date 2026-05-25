// enqueue_weekly_plans — Edge Function invocada cada hora por pg_cron.
//
// Para cada usuario cuya hora local sea {ENQUEUE_DOW} {ENQUEUE_HOUR}, y que
// NO tenga ya un plan/job para la próxima semana, inserta una fila en
// plan_generation_jobs con status='queued'.
//
// Idempotencia garantizada por:
//   - plans_user_week_unique_idx (no se puede tener 2 planes ready por semana)
//   - plan_gen_jobs_user_week_active_idx (no se puede encolar 2 veces el mismo)
//   - ON CONFLICT DO NOTHING al insertar
//
// Autorización: solo service_role. La Edge Function rechaza requests sin
// Authorization: Bearer <SERVICE_ROLE_KEY>.

import { createClient } from "@supabase/supabase-js";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Día y hora (LOCAL del usuario) en los que se dispara la generación del plan
// para la próxima semana. Domingo = 0 en EXTRACT(DOW), 23 = 11pm.
const ENQUEUE_DOW = 0;
const ENQUEUE_HOUR = 23;

Deno.serve(async (req) => {
  // Autorización: solo se llama desde pg_cron con el SERVICE_ROLE_KEY.
  const authHeader = req.headers.get("Authorization") ?? "";
  const expected = `Bearer ${SERVICE_ROLE_KEY}`;
  if (authHeader !== expected) {
    return new Response(JSON.stringify({ error: "unauthorized" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Selecciona usuarios elegibles:
  //   - tienen onboarding completado y al menos un plan ready (no son nuevos)
  //   - en SU timezone es {ENQUEUE_DOW} {ENQUEUE_HOUR}
  //   - NO existe un plan ready para la próxima semana
  //   - NO existe un job queued/running para esa semana
  //
  // El cálculo de "próxima semana" es: lunes que sigue al "hoy local del user".
  // Como esto se dispara domingo 23hs, "hoy local" es domingo y "próximo lunes"
  // es mañana. Usamos AT TIME ZONE para hacer la conversión TZ.
  const { data: rows, error } = await supabase.rpc(
    "pick_users_for_weekly_enqueue",
    { p_dow: ENQUEUE_DOW, p_hour: ENQUEUE_HOUR },
  );

  if (error) {
    console.error("[enqueue_weekly_plans] pick error:", error.message);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }

  const targets = (rows ?? []) as Array<{
    user_id: string;
    target_week_start: string;
  }>;

  if (targets.length === 0) {
    return new Response(
      JSON.stringify({ enqueued: 0, skipped: 0 }),
      { headers: { "Content-Type": "application/json" } },
    );
  }

  // Insert batch con ON CONFLICT DO NOTHING (índice único parcial cubre el caso).
  const { data: inserted, error: insErr } = await supabase
    .from("plan_generation_jobs")
    .upsert(
      targets.map((t) => ({
        user_id: t.user_id,
        target_week_start: t.target_week_start,
        trigger: "cron_weekly",
        status: "queued",
      })),
      { onConflict: "user_id,target_week_start", ignoreDuplicates: true },
    )
    .select("id");

  if (insErr) {
    console.error("[enqueue_weekly_plans] insert error:", insErr.message);
    return new Response(
      JSON.stringify({ error: insErr.message }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }

  return new Response(
    JSON.stringify({
      enqueued: inserted?.length ?? 0,
      candidates: targets.length,
    }),
    { headers: { "Content-Type": "application/json" } },
  );
});
