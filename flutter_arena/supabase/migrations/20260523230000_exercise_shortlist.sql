-- RPC pick_exercise_shortlist: devuelve una shortlist del catálogo lista
-- para meter en el prompt del LLM cuando arma el plan semanal on-demand.
--
-- Estrategia: por cada grupo muscular primario distinto, tomamos hasta
-- p_per_muscle ejercicios filtrados por equipamiento permitido (según
-- profile.place) y nivel (según p_level). Total típico: ~10 × 15 grupos = 150.
--
-- Mapeo de place → equipment:
--   Casa     → body only, dumbbell, bands, kettlebells, exercise ball, foam roll, medicine ball
--   Gimnasio → todos
--   Ambos    → todos
--   (otro)   → todos

CREATE OR REPLACE FUNCTION "public"."pick_exercise_shortlist"(
  "p_place"       "text"    DEFAULT NULL,
  "p_level"       "text"    DEFAULT NULL,
  "p_per_muscle"  integer   DEFAULT 10
)
RETURNS TABLE(
  "id"                       "text",
  "spanish_name"             "text",
  "name"                     "text",
  "equipment"                "text",
  "spanish_equipment"        "text",
  "level"                    "text",
  "primary_muscle"           "text",
  "spanish_primary_muscles"  "text"[]
)
LANGUAGE "plpgsql"
STABLE
SECURITY DEFINER
SET search_path = "public", "pg_catalog"
AS $$
DECLARE
  v_equipment_filter text[];
BEGIN
  -- Mapeo place → equipment permitido.
  IF p_place = 'Casa' THEN
    v_equipment_filter := ARRAY[
      'body only', 'dumbbell', 'bands', 'kettlebells',
      'exercise ball', 'foam roll', 'medicine ball'
    ];
  ELSE
    -- Gimnasio, Ambos, o NULL → sin filtro.
    v_equipment_filter := NULL;
  END IF;

  RETURN QUERY
  WITH base AS (
    SELECT
      e.id,
      e.spanish_name,
      e.name,
      e.equipment,
      e.spanish_equipment,
      e.level,
      e.primary_muscles,
      e.spanish_primary_muscles,
      -- Primer músculo primario en español (clave para el group by). Si no
      -- hay traducción al español, usamos el primero en inglés.
      COALESCE(
        e.spanish_primary_muscles[1],
        e.primary_muscles[1],
        'otro'
      ) AS muscle_key
    FROM public.exercises_catalog e
    WHERE
      (v_equipment_filter IS NULL OR e.equipment = ANY(v_equipment_filter))
      AND (p_level IS NULL OR e.level = p_level)
      -- Excluir cardio puro / stretching del prompt (el plan los pone como
      -- ejercicios de fuerza/hipertrofia mayormente).
      AND e.category NOT IN ('stretching', 'cardio')
      AND array_length(e.primary_muscles, 1) > 0
  ),
  ranked AS (
    SELECT
      *,
      ROW_NUMBER() OVER (
        PARTITION BY muscle_key
        ORDER BY
          -- Beginner-friendly primero para perfiles no avanzados.
          CASE level WHEN 'beginner' THEN 0 WHEN 'intermediate' THEN 1 ELSE 2 END,
          -- Strength antes que olympic/powerlifting para el usuario promedio.
          CASE
            WHEN spanish_name IS NOT NULL THEN 0
            ELSE 1
          END,
          id
      ) AS rn
    FROM base
  )
  SELECT
    r.id,
    r.spanish_name,
    r.name,
    r.equipment,
    r.spanish_equipment,
    r.level,
    r.muscle_key AS primary_muscle,
    r.spanish_primary_muscles
  FROM ranked r
  WHERE r.rn <= GREATEST(p_per_muscle, 1)
  ORDER BY r.muscle_key, r.rn;
END;
$$;

COMMENT ON FUNCTION "public"."pick_exercise_shortlist"("text", "text", integer) IS
  'Devuelve una shortlist del catálogo (~10 ejercicios por grupo muscular) filtrada por place y level. Usado para inyectar al prompt del LLM en generatePlan on-demand.';

REVOKE EXECUTE ON FUNCTION "public"."pick_exercise_shortlist"("text", "text", integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."pick_exercise_shortlist"("text", "text", integer) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."pick_exercise_shortlist"("text", "text", integer) TO "authenticated";
