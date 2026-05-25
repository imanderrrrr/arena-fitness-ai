// process_plan_jobs — worker invocado cada 5 min por pg_cron.
//
// 1. Toma N jobs 'queued' vía RPC claim_plan_jobs (FOR UPDATE SKIP LOCKED).
//    Esto los marca 'running' y aumenta attempts atómicamente.
// 2. Para cada job: lee perfil, detecta si la semana pasada el usuario no
//    entrenó nada, genera plan con Gemini + tool use (búsqueda real en el
//    catálogo + historial), inserta plan con week_start_date.
// 3. Marca el job 'success' (con plan_id) o vuelve a 'queued' si attempts<3,
//    'failed' si attempts>=3.

import { createClient } from "@supabase/supabase-js";
import { generatePlanForUser, type Profile } from "./plan_generator.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const BATCH_SIZE = 5;
const MAX_ATTEMPTS = 3;

type Supabase = ReturnType<typeof createClient>;

async function processJob(
  supabase: Supabase,
  job: {
    id: string;
    user_id: string;
    target_week_start: string;
    trigger: string;
    attempts: number;
  },
): Promise<void> {
  console.log(
    `[process_plan_jobs] job=${job.id} user=${job.user_id} week=${job.target_week_start} attempt=${job.attempts}`,
  );

  // 1. Leer perfil.
  const { data: profile, error: pErr } = await supabase
    .from("profiles")
    .select("*")
    .eq("id", job.user_id)
    .single();

  if (pErr || !profile) {
    throw new Error(`profile lookup failed: ${pErr?.message ?? "no row"}`);
  }

  // 2. Detectar "no entrenó nada la semana pasada". Esto sirve para el flag
  //    de "semana liviana" en el prompt — el LLM podría verlo igual via
  //    read_user_history_summary, pero pasárselo al prompt asegura que lo
  //    considere desde el primer turno.
  const target = new Date(job.target_week_start);
  const lastWeekStart = new Date(target);
  lastWeekStart.setUTCDate(lastWeekStart.getUTCDate() - 7);
  const lastWeekEnd = new Date(target);
  lastWeekEnd.setUTCDate(lastWeekEnd.getUTCDate() - 1);

  const { count } = await supabase
    .from("workout_sessions")
    .select("id", { count: "exact", head: true })
    .eq("user_id", job.user_id)
    .eq("status", "completed")
    .gte("local_date", lastWeekStart.toISOString().slice(0, 10))
    .lte("local_date", lastWeekEnd.toISOString().slice(0, 10));

  const isLowVolumeWeek = (count ?? 0) === 0;

  // 3. Generar plan con Gemini + tool use.
  const { data: planData, rounds, toolCalls } = await generatePlanForUser(
    supabase,
    job.user_id,
    profile as Profile,
    job.target_week_start,
    isLowVolumeWeek,
  );

  console.log(
    `[process_plan_jobs] job=${job.id} plan generado en ${rounds} rounds, ${toolCalls.length} tool calls`,
  );

  // 4. Insertar plan.
  const generationInput = {
    profile_snapshot: profile,
    last_week_completed_sessions: count ?? 0,
    is_low_volume_week: isLowVolumeWeek,
    rounds,
    tool_calls: toolCalls,
    generated_by: "process_plan_jobs/tool-use-v1",
  };

  const { data: plan, error: insErr } = await supabase
    .from("plans")
    .insert({
      user_id: job.user_id,
      data: planData,
      status: "ready",
      week_start_date: job.target_week_start,
      generation_source: "weekly_cron",
      generation_input: generationInput,
    })
    .select("id")
    .single();

  if (insErr) {
    throw new Error(`plan insert failed: ${insErr.message}`);
  }

  // 5. Marcar job success.
  const { error: updErr } = await supabase
    .from("plan_generation_jobs")
    .update({ status: "success", plan_id: plan.id, last_error: null })
    .eq("id", job.id);

  if (updErr) {
    console.error(
      `[process_plan_jobs] job=${job.id} processed but failed to mark success:`,
      updErr.message,
    );
  }
}

async function markFailure(
  supabase: Supabase,
  jobId: string,
  attempts: number,
  err: string,
): Promise<void> {
  const newStatus = attempts >= MAX_ATTEMPTS ? "failed" : "queued";
  const { error } = await supabase
    .from("plan_generation_jobs")
    .update({ status: newStatus, last_error: err.slice(0, 1000) })
    .eq("id", jobId);
  if (error) {
    console.error(
      `[process_plan_jobs] could not mark job ${jobId} as ${newStatus}:`,
      error.message,
    );
  }
}


// ─── HTTP entrypoint ──────────────────────────────────────────────

Deno.serve(async (req) => {
  const authHeader = req.headers.get("Authorization") ?? "";
  if (authHeader !== `Bearer ${SERVICE_ROLE_KEY}`) {
    return new Response(JSON.stringify({ error: "unauthorized" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // claim N jobs (los marca 'running' y suma attempts).
  const { data: claimed, error: claimErr } = await supabase.rpc(
    "claim_plan_jobs",
    { p_limit: BATCH_SIZE },
  );

  if (claimErr) {
    console.error("[process_plan_jobs] claim error:", claimErr.message);
    return new Response(
      JSON.stringify({ error: claimErr.message }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }

  const jobs = (claimed ?? []) as Array<{
    id: string;
    user_id: string;
    target_week_start: string;
    trigger: string;
    attempts: number;
  }>;

  if (jobs.length === 0) {
    return new Response(
      JSON.stringify({ processed: 0 }),
      { headers: { "Content-Type": "application/json" } },
    );
  }

  const results = await Promise.allSettled(
    jobs.map(async (job) => {
      try {
        await processJob(supabase, job);
        return { id: job.id, ok: true };
      } catch (e) {
        const msg = (e as Error).message;
        console.error(`[process_plan_jobs] job=${job.id} failed:`, msg);
        await markFailure(supabase, job.id, job.attempts, msg);
        return { id: job.id, ok: false, error: msg };
      }
    }),
  );

  const okCount = results.filter(
    (r) => r.status === "fulfilled" && r.value.ok,
  ).length;
  const failCount = results.length - okCount;

  return new Response(
    JSON.stringify({
      claimed: jobs.length,
      success: okCount,
      failed: failCount,
    }),
    { headers: { "Content-Type": "application/json" } },
  );
});
