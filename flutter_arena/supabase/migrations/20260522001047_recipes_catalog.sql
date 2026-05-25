-- recipes_catalog
--
-- Catálogo curado de recetas (fuente: Spoonacular). El backend hace lookup
-- aquí antes de pedirle nada al LLM. Si encuentra match compatible con
-- alergias del user, devuelve la receta y el LLM solo genera el coach_tip.
--
-- Filtrado por alergias:
--   - allergens text[]: categorías estándar detectadas (dairy, gluten, etc).
--   - ingredient_blob text generated: todo el texto buscable (EN + ES) en
--     lowercase, para que el resolver pueda hacer ILIKE/substring contra
--     texto libre del perfil (ej: "cilantro", "kiwi").

-- Extensiones requeridas. unaccent va antes del CREATE TABLE porque se usa
-- en match_recipe (función SQL más abajo).
CREATE EXTENSION IF NOT EXISTS "unaccent";

CREATE TABLE IF NOT EXISTS "public"."recipes_catalog" (
    "id" "text" NOT NULL,
    -- 'spoonacular' por ahora; deja la puerta abierta a otras fuentes.
    "source" "text" NOT NULL DEFAULT 'spoonacular'::"text",
    "source_id" "text" NOT NULL,

    -- ─── Datos en inglés (original de Spoonacular) ─────────
    "name_en" "text" NOT NULL,
    -- Estructurado: [{name, amount, unit, original}]
    "ingredients_en" "jsonb" NOT NULL DEFAULT '[]'::"jsonb",
    "steps_en" "text"[] NOT NULL DEFAULT '{}'::"text"[],
    -- Concatenación de "name | amount | unit" de cada ingrediente, lowercase,
    -- para alimentar el ingredient_blob (búsqueda substring).
    "ingredients_blob_en" "text" NOT NULL DEFAULT '',

    -- ─── Datos en español (traducidos por Qwen) ────────────
    -- Pueden ser NULL si la traducción está pendiente (ingest async).
    "name_es" "text",
    "ingredients_es" "jsonb",
    "steps_es" "text"[],
    "ingredients_blob_es" "text" DEFAULT '',

    -- ─── Macros (de Spoonacular, confiables) ───────────────
    "servings" integer NOT NULL DEFAULT 1,
    "ready_in_minutes" integer,
    "calories_per_serving" integer NOT NULL DEFAULT 0,
    "protein_g" integer NOT NULL DEFAULT 0,
    "carbs_g" integer NOT NULL DEFAULT 0,
    "fats_g" integer NOT NULL DEFAULT 0,
    "fiber_g" integer,

    -- ─── Categorías de Spoonacular ─────────────────────────
    -- breakfast, lunch, dinner, snack, dessert, soup, salad, side dish, etc.
    "dish_types" "text"[] NOT NULL DEFAULT '{}'::"text"[],
    -- italian, mexican, asian, etc.
    "cuisines" "text"[] NOT NULL DEFAULT '{}'::"text"[],
    -- vegetarian, vegan, gluten free, dairy free, ketogenic, paleo, etc.
    "diets" "text"[] NOT NULL DEFAULT '{}'::"text"[],

    -- ─── Alergenos detectados (categorías estándar) ────────
    -- Valores posibles: dairy, gluten, egg, peanut, treeNut, shellfish, fish,
    -- soy, sesame, sulfite. Detectado al ingest combinando flags de Spoonacular
    -- + scan propio de keywords sobre ingredients_en/es.
    "allergens" "text"[] NOT NULL DEFAULT '{}'::"text"[],

    -- ─── Misc ──────────────────────────────────────────────
    "image_url" "text",
    "source_url" "text",
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    "updated_at" timestamp with time zone NOT NULL DEFAULT "now"(),

    -- ─── Blob de búsqueda (substring para alergias custom) ─
    -- Generated column con SOLO lower(); unaccent NO se aplica acá porque
    -- la función no es IMMUTABLE y Postgres rechaza usarla en generated
    -- columns. La normalización de acentos se hace en runtime dentro de
    -- match_recipe (LANGUAGE sql STABLE acepta unaccent).
    "ingredient_blob" "text" GENERATED ALWAYS AS (
      lower(
        coalesce("name_en", '') || ' ' ||
        coalesce("name_es", '') || ' ' ||
        coalesce("ingredients_blob_en", '') || ' ' ||
        coalesce("ingredients_blob_es", '')
      )
    ) STORED,

    -- ─── Texto para trigram match (nombres EN+ES) ──────────
    "search_text" "text" GENERATED ALWAYS AS (
      lower(coalesce("name_en", '') || ' ' || coalesce("name_es", ''))
    ) STORED,

    CONSTRAINT "recipes_catalog_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "recipes_catalog_source_check"
      CHECK ("source" IN ('spoonacular', 'manual', 'gemini'))
);

ALTER TABLE "public"."recipes_catalog" OWNER TO "postgres";

COMMENT ON TABLE "public"."recipes_catalog" IS
  'Catálogo público de recetas con macros confiables. Read-only para users autenticados; write-only por service_role (seed script).';
COMMENT ON COLUMN "public"."recipes_catalog"."allergens" IS
  'Categorías estándar detectadas: dairy, gluten, egg, peanut, treeNut, shellfish, fish, soy, sesame, sulfite.';
COMMENT ON COLUMN "public"."recipes_catalog"."ingredient_blob" IS
  'Blob lowercase sin acentos para búsqueda substring de alergias custom (texto libre del perfil).';

-- ─── Índices ───────────────────────────────────────────────
-- Trigram sobre search_text (matching por nombre, EN+ES).
CREATE INDEX "recipes_catalog_search_trgm_idx"
  ON "public"."recipes_catalog" USING "gin" ("search_text" "public"."gin_trgm_ops");

-- Trigram sobre ingredient_blob (búsqueda substring de alergias custom).
CREATE INDEX "recipes_catalog_blob_trgm_idx"
  ON "public"."recipes_catalog" USING "gin" ("ingredient_blob" "public"."gin_trgm_ops");

-- Búsquedas por macros (ej: filtrar comidas con <400 kcal).
CREATE INDEX "recipes_catalog_calories_idx"
  ON "public"."recipes_catalog" ("calories_per_serving");

-- Búsquedas por dish_type (breakfast, dinner, etc).
CREATE INDEX "recipes_catalog_dish_types_idx"
  ON "public"."recipes_catalog" USING "gin" ("dish_types");

-- Búsquedas por allergens (array overlap con las del user).
CREATE INDEX "recipes_catalog_allergens_idx"
  ON "public"."recipes_catalog" USING "gin" ("allergens");

-- ─── Trigger updated_at ────────────────────────────────────
CREATE TRIGGER "recipes_catalog_set_updated_at"
  BEFORE UPDATE ON "public"."recipes_catalog"
  FOR EACH ROW EXECUTE FUNCTION "public"."tg_set_updated_at"();

-- ─── RLS ───────────────────────────────────────────────────
ALTER TABLE "public"."recipes_catalog" ENABLE ROW LEVEL SECURITY;

-- Read-only para cualquier user autenticado. Las escrituras pasan por
-- service_role (que bypassea RLS) desde el seed script y el resolver.
CREATE POLICY "Authenticated read recipes"
  ON "public"."recipes_catalog" FOR SELECT
  TO "authenticated" USING (true);

-- ─── Función de match con filtros de alergias ──────────────
-- Llamada por el resolver: dado un nombre de sugerencia + arrays de
-- alergias del user, devuelve hasta `limit` recetas ordenadas por relevancia,
-- excluyendo las que chocan con alergias.
--
-- Parámetros:
--   q                 = nombre buscado (ej: "bowl de pollo con arroz").
--   known_allergens   = categorías estándar a evitar (ej: ARRAY['dairy', 'gluten']).
--   custom_terms      = términos libres a evitar (ej: ARRAY['cilantro', 'kiwi']).
--   threshold         = similarity mínima (default 0.2; entre 0 y 1).
--   max_results       = cantidad máxima de candidatos a devolver (default 5).
CREATE OR REPLACE FUNCTION "public"."match_recipe"(
    "q" "text",
    "known_allergens" "text"[] DEFAULT ARRAY[]::"text"[],
    "custom_terms" "text"[] DEFAULT ARRAY[]::"text"[],
    "threshold" double precision DEFAULT 0.2,
    "max_results" integer DEFAULT 5
) RETURNS TABLE(
    "id" "text",
    "name_es" "text",
    "name_en" "text",
    "score" double precision
)
LANGUAGE "sql" STABLE
AS $$
  select
    rc.id,
    rc.name_es,
    rc.name_en,
    similarity(lower(q), rc.search_text) as score
  from public.recipes_catalog rc
  where
    -- Pasada 1: similarity por nombre.
    lower(q) % rc.search_text
    and similarity(lower(q), rc.search_text) >= threshold
    -- Pasada 2: no debe tener ninguna categoría que el user marcó.
    and not (rc.allergens && known_allergens)
    -- Pasada 3: ningún término libre del user puede aparecer en el blob.
    -- unaccent se aplica en runtime a ambos lados (el blob NO lo tiene
    -- pre-aplicado porque las generated columns no permiten funciones STABLE).
    and not exists (
      select 1 from unnest(custom_terms) as t
      where length(t) >= 3
        and unaccent(rc.ingredient_blob) like '%' || lower(unaccent(t)) || '%'
    )
  order by score desc
  limit max_results;
$$;

ALTER FUNCTION "public"."match_recipe"("text", "text"[], "text"[], double precision, integer)
  OWNER TO "postgres";

-- ─── Grants ────────────────────────────────────────────────
GRANT ALL ON TABLE "public"."recipes_catalog" TO "anon";
GRANT ALL ON TABLE "public"."recipes_catalog" TO "authenticated";
GRANT ALL ON TABLE "public"."recipes_catalog" TO "service_role";

GRANT ALL ON FUNCTION "public"."match_recipe"("text", "text"[], "text"[], double precision, integer) TO "anon";
GRANT ALL ON FUNCTION "public"."match_recipe"("text", "text"[], "text"[], double precision, integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."match_recipe"("text", "text"[], "text"[], double precision, integer) TO "service_role";

-- ─── Ampliar CHECK de meal_recipes.source ──────────────────
-- La migración 0002 limitaba source a 'gemini'. Ahora el resolver puede
-- devolver recetas con origen 'catalog' (match en recipes_catalog) o
-- 'spoonacular' (recién ingresada). Reemplazamos el constraint.
ALTER TABLE "public"."meal_recipes"
  DROP CONSTRAINT IF EXISTS "meal_recipes_source_check";
ALTER TABLE "public"."meal_recipes"
  ADD CONSTRAINT "meal_recipes_source_check"
  CHECK ("source" IN ('gemini', 'catalog', 'spoonacular'));
