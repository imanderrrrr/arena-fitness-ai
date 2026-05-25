-- Weekly plan schema — soporte para pre-generación semanal en background.
--
-- Cambios:
--   1. profiles.timezone: IANA TZ del usuario (ej "America/Argentina/Buenos_Aires").
--      Lo usa el cron para saber cuándo es "domingo 23hs local" para este user.
--   2. plans.week_start_date: lunes (DATE) al que pertenece este plan. Permite
--      tener un plan por semana en lugar de "el más reciente es el activo".
--      NULL = plan legacy (anterior al cambio) — el resolver hace fallback.
--   3. plans.generation_source: trazabilidad de por qué se generó este plan
--      ('onboarding' | 'weekly_cron' | 'manual_regen').
--   4. plans.generation_input: snapshot JSONB del perfil + resumen del historial
--      que se le pasó al LLM. Auditoría + reproducibilidad si hay que debuggear
--      "¿por qué este plan está raro?".
--
-- Idempotencia del cron se garantiza con el índice único parcial
-- plans_user_week_unique: imposible crear dos planes 'ready' para la misma
-- (user_id, week_start_date).


-- ─── profiles.timezone ────────────────────────────────────────────

ALTER TABLE "public"."profiles"
  ADD COLUMN IF NOT EXISTS "timezone" "text" NOT NULL
    DEFAULT 'America/Argentina/Buenos_Aires';

COMMENT ON COLUMN "public"."profiles"."timezone" IS
  'IANA TZ del usuario. Usado por el cron para decidir cuándo regenerar el plan semanal en hora local.';


-- ─── plans: columnas nuevas ───────────────────────────────────────

ALTER TABLE "public"."plans"
  ADD COLUMN IF NOT EXISTS "week_start_date"   "date",
  ADD COLUMN IF NOT EXISTS "generation_source" "text",
  ADD COLUMN IF NOT EXISTS "generation_input"  "jsonb";

ALTER TABLE "public"."plans"
  ADD CONSTRAINT "plans_generation_source_check"
    CHECK (
      "generation_source" IS NULL
      OR "generation_source" IN ('onboarding', 'weekly_cron', 'manual_regen')
    );

COMMENT ON COLUMN "public"."plans"."week_start_date" IS
  'Lunes (DATE) de la semana a la que aplica este plan. NULL para planes legacy.';

COMMENT ON COLUMN "public"."plans"."generation_source" IS
  'De dónde vino la generación: onboarding | weekly_cron | manual_regen.';

COMMENT ON COLUMN "public"."plans"."generation_input" IS
  'Snapshot del perfil + resumen de historial pasados al LLM. Auditoría.';


-- ─── índices ──────────────────────────────────────────────────────

-- 1 plan 'ready' por (user, semana). Idempotencia del cron.
CREATE UNIQUE INDEX IF NOT EXISTS "plans_user_week_unique_idx"
  ON "public"."plans" ("user_id", "week_start_date")
  WHERE "week_start_date" IS NOT NULL AND "status" = 'ready';

-- Lookup por (user, semana) — usado por currentPlan(clientDate).
CREATE INDEX IF NOT EXISTS "plans_user_week_idx"
  ON "public"."plans" ("user_id", "week_start_date" DESC)
  WHERE "week_start_date" IS NOT NULL;


-- ─── Helpers de fechas ────────────────────────────────────────────

-- Devuelve el lunes de la semana de `d` (lunes=0 en nuestra convención).
-- date_trunc('week', d) ya tira lunes en ISO 8601.
CREATE OR REPLACE FUNCTION "public"."monday_of_week"("d" "date")
RETURNS "date"
LANGUAGE "sql"
IMMUTABLE
AS $$
  SELECT (date_trunc('week', d::timestamp))::date;
$$;

COMMENT ON FUNCTION "public"."monday_of_week"("date") IS
  'Devuelve el lunes (DATE) de la semana ISO a la que pertenece d.';

-- pick_users_for_weekly_enqueue() se define en la siguiente migración
-- (20260523210001_plan_generation_jobs.sql), donde ya existe la tabla
-- plan_generation_jobs que la función referencia.
