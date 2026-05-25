-- plan_generation_jobs — cola para la generación de planes en background.
--
-- Flujo:
--   1. cron horario (enqueue_weekly_plans) busca usuarios cuya hora local sea
--      domingo 23hs y NO tengan ya un plan/job para la próxima semana.
--      Inserta filas acá con status='queued'.
--   2. worker cada 5 min (process_plan_jobs) toma N jobs queued, los marca
--      'running' con FOR UPDATE SKIP LOCKED, los procesa, los marca 'success'
--      o 'failed' (con retry hasta attempts=3).
--
-- Idempotencia: el índice único parcial plan_gen_jobs_user_week_active_idx
-- impide encolar dos veces el mismo (user, semana objetivo).


CREATE TABLE IF NOT EXISTS "public"."plan_generation_jobs" (
    "id"                "uuid" PRIMARY KEY DEFAULT "gen_random_uuid"(),
    "user_id"           "uuid" NOT NULL,
    "target_week_start" "date" NOT NULL,
    "trigger"           "text" NOT NULL,
    "status"            "text" NOT NULL DEFAULT 'queued',
    "attempts"          integer NOT NULL DEFAULT 0,
    "last_error"        "text",
    "plan_id"           "uuid",
    "created_at"        timestamp with time zone NOT NULL DEFAULT "now"(),
    "updated_at"        timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "plan_generation_jobs_trigger_check"
      CHECK ("trigger" IN ('cron_weekly', 'manual_regen')),
    CONSTRAINT "plan_generation_jobs_status_check"
      CHECK ("status" IN ('queued', 'running', 'success', 'failed')),
    CONSTRAINT "plan_generation_jobs_attempts_check"
      CHECK ("attempts" >= 0),
    CONSTRAINT "plan_generation_jobs_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE,
    CONSTRAINT "plan_generation_jobs_plan_id_fkey"
      FOREIGN KEY ("plan_id") REFERENCES "public"."plans"("id") ON DELETE SET NULL
);

ALTER TABLE "public"."plan_generation_jobs" OWNER TO "postgres";

COMMENT ON TABLE "public"."plan_generation_jobs" IS
  'Cola de jobs para generar planes en background. Trazabilidad de qué corrió, qué falló, retries.';


-- Evita encolar dos jobs para el mismo (user, semana). status='success'/'failed'
-- NO bloquean re-encolar (puede ser que el job falló y queremos un manual_regen).
CREATE UNIQUE INDEX IF NOT EXISTS "plan_gen_jobs_user_week_active_idx"
  ON "public"."plan_generation_jobs" ("user_id", "target_week_start")
  WHERE "status" IN ('queued', 'running');

-- Para que el worker barra rápido la cola.
CREATE INDEX IF NOT EXISTS "plan_gen_jobs_status_created_idx"
  ON "public"."plan_generation_jobs" ("status", "created_at")
  WHERE "status" = 'queued';

-- Trigger para updated_at automático.
CREATE OR REPLACE FUNCTION "public"."plan_gen_jobs_set_updated_at"()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER "plan_gen_jobs_updated_at"
  BEFORE UPDATE ON "public"."plan_generation_jobs"
  FOR EACH ROW
  EXECUTE FUNCTION "public"."plan_gen_jobs_set_updated_at"();


-- ─── RLS ──────────────────────────────────────────────────────────
-- Los Edge Functions del cron usan service_role (bypass RLS).
-- El usuario solo lee los SUYOS (para debug/visibilidad si en algún momento
-- exponemos el estado en la app).

ALTER TABLE "public"."plan_generation_jobs" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own jobs"
  ON "public"."plan_generation_jobs" FOR SELECT
  USING ("auth"."uid"() = "user_id");

-- NO policies de INSERT/UPDATE/DELETE para authenticated:
-- solo service_role manipula la cola.


GRANT ALL ON TABLE "public"."plan_generation_jobs" TO "anon";
GRANT ALL ON TABLE "public"."plan_generation_jobs" TO "authenticated";
GRANT ALL ON TABLE "public"."plan_generation_jobs" TO "service_role";


-- ─── RPC: pick_users_for_weekly_enqueue ───────────────────────────
--
-- Devuelve (user_id, target_week_start) de usuarios elegibles para que el
-- cron horario les encole un job de generación del plan de la próxima semana.
--
-- Criterios:
--   - Tienen onboarding completado.
--   - En SU timezone, ahora mismo es {p_dow} {p_hour}.
--   - Ya tienen al menos un plan ready (no son nuevos — esos generan
--     on-demand al onboardear).
--   - NO existe ya un plan 'ready' para la próxima semana.
--   - NO existe un job queued/running para esa semana.
--
-- p_dow: 0=domingo, 1=lunes, ... (formato de EXTRACT(DOW)).
-- p_hour: 0-23 hora local.

CREATE OR REPLACE FUNCTION "public"."pick_users_for_weekly_enqueue"(
  "p_dow"  integer DEFAULT 0,
  "p_hour" integer DEFAULT 23
)
RETURNS TABLE("user_id" "uuid", "target_week_start" "date")
LANGUAGE "sql"
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
  WITH eligible AS (
    SELECT
      p.id AS user_id,
      (now() AT TIME ZONE p.timezone)::date AS local_today
    FROM public.profiles p
    WHERE p.onboarding_completed = true
      AND EXTRACT(DOW  FROM (now() AT TIME ZONE p.timezone))::int = p_dow
      AND EXTRACT(HOUR FROM (now() AT TIME ZONE p.timezone))::int = p_hour
      AND EXISTS (
        SELECT 1 FROM public.plans pl
        WHERE pl.user_id = p.id AND pl.status = 'ready'
      )
  ),
  targets AS (
    SELECT
      user_id,
      public.monday_of_week((local_today + interval '7 days')::date) AS target_week_start
    FROM eligible
  )
  SELECT t.user_id, t.target_week_start
  FROM targets t
  WHERE NOT EXISTS (
    SELECT 1 FROM public.plans pl
    WHERE pl.user_id = t.user_id
      AND pl.week_start_date = t.target_week_start
      AND pl.status = 'ready'
  )
  AND NOT EXISTS (
    SELECT 1 FROM public.plan_generation_jobs j
    WHERE j.user_id = t.user_id
      AND j.target_week_start = t.target_week_start
      AND j.status IN ('queued', 'running')
  );
$$;

COMMENT ON FUNCTION "public"."pick_users_for_weekly_enqueue"(integer, integer) IS
  'Devuelve usuarios elegibles para el cron de pre-generación semanal. Filtra por TZ del user, descarta los que ya tienen plan/job para la semana objetivo.';

REVOKE EXECUTE ON FUNCTION "public"."pick_users_for_weekly_enqueue"(integer, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."pick_users_for_weekly_enqueue"(integer, integer) TO "service_role";


-- ─── RPC: claim_plan_jobs ─────────────────────────────────────────
--
-- Worker (process_plan_jobs) lo invoca cada 5 min. Toma N jobs 'queued' con
-- FOR UPDATE SKIP LOCKED, los marca 'running' atómicamente y los devuelve
-- al caller. Garantiza que dos workers concurrentes no procesen el mismo job.

CREATE OR REPLACE FUNCTION "public"."claim_plan_jobs"(
  "p_limit" integer DEFAULT 5
)
RETURNS TABLE(
  "id"                "uuid",
  "user_id"           "uuid",
  "target_week_start" "date",
  "trigger"           "text",
  "attempts"          integer
)
LANGUAGE "plpgsql"
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
BEGIN
  RETURN QUERY
  WITH picked AS (
    SELECT j.id
    FROM public.plan_generation_jobs j
    WHERE j.status = 'queued'
    ORDER BY j.created_at ASC
    LIMIT p_limit
    FOR UPDATE SKIP LOCKED
  )
  UPDATE public.plan_generation_jobs j
     SET status = 'running',
         attempts = j.attempts + 1,
         updated_at = now()
    FROM picked
   WHERE j.id = picked.id
  RETURNING j.id, j.user_id, j.target_week_start, j.trigger, j.attempts;
END;
$$;

COMMENT ON FUNCTION "public"."claim_plan_jobs"(integer) IS
  'Toma N jobs queued (FOR UPDATE SKIP LOCKED), los marca running, incrementa attempts. Devuelve los jobs claimed para que el worker los procese.';

REVOKE EXECUTE ON FUNCTION "public"."claim_plan_jobs"(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."claim_plan_jobs"(integer) TO "service_role";
