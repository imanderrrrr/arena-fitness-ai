-- RPCs auxiliares para el tool use del worker process_plan_jobs.
--
--   - search_exercises:           catálogo, búsqueda con filtros.
--   - read_user_history_summary:  resumen estructurado de sesiones+sets recientes.
--
-- Las dos las invoca Gemini vía function calling cuando arma el plan semanal.


-- ─── RPC: search_exercises ────────────────────────────────────────
--
-- Busca en exercises_catalog combinando texto libre con filtros estructurados.
-- Devuelve campos básicos suficientes para que la IA decida (sin instrucciones
-- ni imágenes, que son blobs grandes — eso se trae con get_exercise_detail).
--
-- p_query:     texto libre — matchea contra name, spanish_name, primary/secondary
--              muscles (ES y EN), category. NULL = sin filtro.
-- p_equipment: array de equipos válidos (ej ['body only','dumbbell']). NULL = todos.
-- p_level:     array de niveles (ej ['beginner','intermediate']). NULL = todos.
-- p_limit:     max resultados (cap a 20 para no inflar el contexto del LLM).

CREATE OR REPLACE FUNCTION "public"."search_exercises"(
  "p_query"     "text"     DEFAULT NULL,
  "p_equipment" "text"[]   DEFAULT NULL,
  "p_level"     "text"[]   DEFAULT NULL,
  "p_limit"     integer    DEFAULT 10
)
RETURNS TABLE(
  "id"                "text",
  "name"              "text",
  "spanish_name"      "text",
  "equipment"         "text",
  "spanish_equipment" "text",
  "level"             "text",
  "category"          "text",
  "mechanic"          "text",
  "primary_muscles"   "text"[],
  "spanish_primary_muscles"   "text"[],
  "secondary_muscles" "text"[],
  "spanish_secondary_muscles" "text"[]
)
LANGUAGE "sql"
STABLE
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
  SELECT
    e.id,
    e.name,
    e.spanish_name,
    e.equipment,
    e.spanish_equipment,
    e.level,
    e.category,
    e.mechanic,
    e.primary_muscles,
    e.spanish_primary_muscles,
    e.secondary_muscles,
    e.spanish_secondary_muscles
  FROM public.exercises_catalog e
  WHERE
    (p_equipment IS NULL OR e.equipment = ANY(p_equipment))
    AND (p_level IS NULL OR e.level = ANY(p_level))
    AND (
      p_query IS NULL
      OR p_query = ''
      OR lower(e.name) LIKE '%' || lower(p_query) || '%'
      OR lower(coalesce(e.spanish_name, '')) LIKE '%' || lower(p_query) || '%'
      OR lower(coalesce(e.category, '')) LIKE '%' || lower(p_query) || '%'
      OR EXISTS (
        SELECT 1 FROM unnest(
          e.primary_muscles
          || e.secondary_muscles
          || e.spanish_primary_muscles
          || e.spanish_secondary_muscles
        ) AS m
        WHERE lower(m) LIKE '%' || lower(p_query) || '%'
      )
    )
  ORDER BY
    -- Match exacto en spanish_name primero, luego en name, luego el resto.
    CASE
      WHEN p_query IS NOT NULL AND lower(coalesce(e.spanish_name, '')) = lower(p_query) THEN 0
      WHEN p_query IS NOT NULL AND lower(e.name) = lower(p_query) THEN 1
      ELSE 2
    END,
    e.name
  LIMIT LEAST(p_limit, 20);
$$;

COMMENT ON FUNCTION "public"."search_exercises"("text", "text"[], "text"[], integer) IS
  'Busca en exercises_catalog con texto libre + filtros. Usado por Gemini tool use al armar planes semanales.';

REVOKE EXECUTE ON FUNCTION "public"."search_exercises"("text", "text"[], "text"[], integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."search_exercises"("text", "text"[], "text"[], integer) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."search_exercises"("text", "text"[], "text"[], integer) TO "authenticated";


-- ─── RPC: read_user_history_summary ───────────────────────────────
--
-- Resumen estructurado del historial reciente del usuario. La IA lo usa para
-- decidir progresión: si el usuario hizo press banca con 60kg/8reps las 3
-- últimas semanas → subir a 62.5kg. Si abandonó sentadilla 2 veces → bajar
-- volumen o cambiar variante.
--
-- Estructura del JSON devuelto:
-- {
--   "weeks_analyzed": 2,
--   "total_sessions_completed": 5,
--   "total_sessions_abandoned": 1,
--   "by_exercise": [
--     {
--       "exercise_name": "Press Banca",
--       "muscle_group": "pecho",
--       "times_logged": 3,
--       "avg_weight_kg": 60.5,
--       "max_weight_kg": 65,
--       "avg_reps": 7.8,
--       "total_sets": 9
--     },
--     ...
--   ],
--   "abandoned_workouts": [
--     { "workout_name": "Tren inferior", "local_date": "2026-05-19" }
--   ]
-- }

CREATE OR REPLACE FUNCTION "public"."read_user_history_summary"(
  "p_user_id"     "uuid",
  "p_weeks_back"  integer DEFAULT 2
)
RETURNS "jsonb"
LANGUAGE "sql"
STABLE
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
  WITH window_def AS (
    SELECT (CURRENT_DATE - (p_weeks_back * 7))::date AS since
  ),
  sessions AS (
    SELECT s.*
    FROM public.workout_sessions s, window_def w
    WHERE s.user_id = p_user_id
      AND s.local_date >= w.since
  ),
  by_exercise AS (
    SELECT
      l.exercise_name,
      MAX(l.muscle_group) AS muscle_group,
      COUNT(DISTINCT l.session_id) AS times_logged,
      ROUND(AVG(l.weight_kg)::numeric, 1) AS avg_weight_kg,
      MAX(l.weight_kg) AS max_weight_kg,
      ROUND(AVG(l.reps)::numeric, 1) AS avg_reps,
      COUNT(*) AS total_sets
    FROM public.exercise_logs l
    JOIN sessions s ON s.id = l.session_id
    WHERE s.status = 'completed'
    GROUP BY l.exercise_name
    ORDER BY COUNT(*) DESC
  )
  SELECT jsonb_build_object(
    'weeks_analyzed', p_weeks_back,
    'total_sessions_completed', (SELECT COUNT(*) FROM sessions WHERE status = 'completed'),
    'total_sessions_abandoned', (SELECT COUNT(*) FROM sessions WHERE status = 'abandoned'),
    'by_exercise', COALESCE(
      (SELECT jsonb_agg(
        jsonb_build_object(
          'exercise_name', exercise_name,
          'muscle_group', muscle_group,
          'times_logged', times_logged,
          'avg_weight_kg', avg_weight_kg,
          'max_weight_kg', max_weight_kg,
          'avg_reps', avg_reps,
          'total_sets', total_sets
        )
      ) FROM by_exercise),
      '[]'::jsonb
    ),
    'abandoned_workouts', COALESCE(
      (SELECT jsonb_agg(
        jsonb_build_object(
          'workout_name', workout_name,
          'local_date', local_date
        )
      ) FROM sessions WHERE status = 'abandoned'),
      '[]'::jsonb
    )
  );
$$;

COMMENT ON FUNCTION "public"."read_user_history_summary"("uuid", integer) IS
  'Resumen estructurado del historial reciente del usuario (sesiones + sets). Usado por Gemini tool use para decidir progresión.';

REVOKE EXECUTE ON FUNCTION "public"."read_user_history_summary"("uuid", integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."read_user_history_summary"("uuid", integer) TO "service_role";


-- ─── RPC: read_recent_adjustments ─────────────────────────────────
--
-- Devuelve los workout_adjustments del usuario en las últimas N semanas.
-- La IA los usa como "contexto blando" — si en la última semana el coach
-- ajustó volumen 3 veces por dolor de hombro, el plan nuevo debería
-- considerarlo.

CREATE OR REPLACE FUNCTION "public"."read_recent_adjustments"(
  "p_user_id"     "uuid",
  "p_weeks_back"  integer DEFAULT 2
)
RETURNS "jsonb"
LANGUAGE "sql"
STABLE
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
  WITH adjs AS (
    SELECT
      a.local_date,
      a.action_type,
      a.summary,
      a.details
    FROM public.workout_adjustments a
    WHERE a.user_id = p_user_id
      AND a.local_date >= (CURRENT_DATE - (p_weeks_back * 7))::date
    ORDER BY a.local_date DESC
    LIMIT 20
  )
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'local_date', local_date,
        'action_type', action_type,
        'summary', summary,
        'details', details
      )
    ),
    '[]'::jsonb
  )
  FROM adjs;
$$;

COMMENT ON FUNCTION "public"."read_recent_adjustments"("uuid", integer) IS
  'Devuelve workout_adjustments recientes del usuario. Usado por Gemini tool use para contexto al armar el plan.';

REVOKE EXECUTE ON FUNCTION "public"."read_recent_adjustments"("uuid", integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."read_recent_adjustments"("uuid", integer) TO "service_role";


-- ─── RPC: get_exercise_detail ─────────────────────────────────────
--
-- Detalle completo de un ejercicio del catálogo por id. La IA lo usa
-- cuando quiere confirmar la mecánica o leer las instrucciones antes
-- de incluir un ejercicio en el plan.

CREATE OR REPLACE FUNCTION "public"."get_exercise_detail"(
  "p_id" "text"
)
RETURNS "jsonb"
LANGUAGE "sql"
STABLE
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
  SELECT jsonb_build_object(
    'id', e.id,
    'name', e.name,
    'spanish_name', e.spanish_name,
    'equipment', e.equipment,
    'spanish_equipment', e.spanish_equipment,
    'level', e.level,
    'spanish_level', e.spanish_level,
    'category', e.category,
    'mechanic', e.mechanic,
    'force', e.force,
    'primary_muscles', e.primary_muscles,
    'spanish_primary_muscles', e.spanish_primary_muscles,
    'secondary_muscles', e.secondary_muscles,
    'spanish_secondary_muscles', e.spanish_secondary_muscles,
    'instructions', e.instructions,
    'spanish_instructions', e.spanish_instructions
  )
  FROM public.exercises_catalog e
  WHERE e.id = p_id
  LIMIT 1;
$$;

COMMENT ON FUNCTION "public"."get_exercise_detail"("text") IS
  'Detalle completo de un ejercicio del catálogo por id. Usado por Gemini tool use.';

REVOKE EXECUTE ON FUNCTION "public"."get_exercise_detail"("text") FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."get_exercise_detail"("text") TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."get_exercise_detail"("text") TO "authenticated";
