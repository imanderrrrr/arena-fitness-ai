-- Cron jobs para la pre-generación semanal de planes.
--
-- Esta migración:
--   1. Activa pg_cron y pg_net.
--   2. Crea schedule_weekly_plan_jobs() — función helper que crea/actualiza
--      los cron jobs leyendo el SERVICE_ROLE_KEY desde Vault.
--
-- Cómo activar después de aplicar la migración:
--   a) En Supabase Dashboard → Project Settings → Vault → crear secret:
--        name:  service_role_key
--        value: {tu SERVICE_ROLE_KEY}
--   b) Ejecutar (UNA vez):
--        SELECT public.schedule_weekly_plan_jobs();
--
-- Si querés sacar los cron jobs:
--   SELECT cron.unschedule('enqueue-weekly-plans');
--   SELECT cron.unschedule('process-plan-jobs');


-- ─── Extensiones ──────────────────────────────────────────────────

CREATE EXTENSION IF NOT EXISTS "pg_cron";
CREATE EXTENSION IF NOT EXISTS "pg_net";


-- ─── Helper: leer secret del vault ────────────────────────────────

CREATE OR REPLACE FUNCTION "public"."_get_service_role_key"()
RETURNS "text"
LANGUAGE "sql"
SECURITY DEFINER
SET search_path = "vault", "pg_catalog"
AS $$
  SELECT decrypted_secret
    FROM vault.decrypted_secrets
   WHERE name = 'service_role_key'
   LIMIT 1;
$$;

COMMENT ON FUNCTION "public"."_get_service_role_key"() IS
  'Lee el SERVICE_ROLE_KEY del Vault. Usado por los cron jobs para autenticar contra las Edge Functions.';


-- ─── Helper: setup de los cron jobs ───────────────────────────────

CREATE OR REPLACE FUNCTION "public"."schedule_weekly_plan_jobs"(
  "supabase_url" "text" DEFAULT 'https://vxqniyzyadnkpktzzfdt.supabase.co'
) RETURNS "void"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_service_key text;
  v_enqueue_url text;
  v_process_url text;
BEGIN
  v_service_key := public._get_service_role_key();
  IF v_service_key IS NULL OR v_service_key = '' THEN
    RAISE EXCEPTION 'service_role_key no está en Vault. Crealo desde Dashboard → Vault antes de invocar esta función.';
  END IF;

  v_enqueue_url := supabase_url || '/functions/v1/enqueue_weekly_plans';
  v_process_url := supabase_url || '/functions/v1/process_plan_jobs';

  -- Si ya existen jobs con esos nombres, los borramos para re-crearlos limpios.
  PERFORM cron.unschedule(jobname)
    FROM cron.job
    WHERE jobname IN ('enqueue-weekly-plans', 'process-plan-jobs');

  -- enqueue: cada hora a los :00 UTC.
  -- La Edge Function adentro filtra por TZ del usuario (domingo 23hs local).
  PERFORM cron.schedule(
    'enqueue-weekly-plans',
    '0 * * * *',
    format(
      $cmd$
      SELECT net.http_post(
        url := %L,
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || public._get_service_role_key()
        ),
        body := '{}'::jsonb
      )
      $cmd$,
      v_enqueue_url
    )
  );

  -- worker: cada 5 min, toma N jobs queued y los procesa.
  PERFORM cron.schedule(
    'process-plan-jobs',
    '*/5 * * * *',
    format(
      $cmd$
      SELECT net.http_post(
        url := %L,
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || public._get_service_role_key()
        ),
        body := '{}'::jsonb
      )
      $cmd$,
      v_process_url
    )
  );
END;
$$;

COMMENT ON FUNCTION "public"."schedule_weekly_plan_jobs"("text") IS
  'Registra/re-registra los cron jobs enqueue-weekly-plans (hora) y process-plan-jobs (cada 5 min). Requiere que el secret service_role_key esté en Vault.';

-- Restringimos quién puede llamar a estas funciones administrativas.
REVOKE EXECUTE ON FUNCTION "public"."_get_service_role_key"() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION "public"."schedule_weekly_plan_jobs"("text") FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."_get_service_role_key"() TO "postgres";
GRANT EXECUTE ON FUNCTION "public"."schedule_weekly_plan_jobs"("text") TO "postgres";
