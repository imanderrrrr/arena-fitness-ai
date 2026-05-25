-- meal_recipes
--
-- Cache de recetas generadas por Gemini para las "suggestions" que vienen
-- en el plan nutricional (PlanMeal.suggestions). Es contextualizado por user:
-- la misma sugerencia ("Bowl de pollo con arroz") puede dar resultados
-- distintos según alergias, objetivo, etc. del perfil.
--
-- PK compuesta (user_id, suggestion_key) para que cada user tenga su propia
-- cache; cache hit cuando el mismo user vuelve a abrir la misma sugerencia.

CREATE TABLE IF NOT EXISTS "public"."meal_recipes" (
    "user_id" "uuid" NOT NULL,
    "suggestion_key" "text" NOT NULL,
    "suggestion_display" "text" NOT NULL,
    "data" "jsonb" NOT NULL,
    "source" "text" DEFAULT 'gemini'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "meal_recipes_pkey" PRIMARY KEY ("user_id", "suggestion_key"),
    CONSTRAINT "meal_recipes_source_check" CHECK ("source" IN ('gemini')),
    CONSTRAINT "meal_recipes_user_id_fkey" FOREIGN KEY ("user_id")
      REFERENCES "auth"."users"("id") ON DELETE CASCADE
);

ALTER TABLE "public"."meal_recipes" OWNER TO "postgres";

COMMENT ON TABLE "public"."meal_recipes" IS 'Recetas detalladas (ingredientes + pasos + macros) generadas por Gemini a partir de PlanMeal.suggestions. Cache por (user_id, suggestion_key normalizado).';
COMMENT ON COLUMN "public"."meal_recipes"."suggestion_key" IS 'Nombre de la sugerencia normalizado (lowercase + collapse whitespace). Determinístico.';
COMMENT ON COLUMN "public"."meal_recipes"."suggestion_display" IS 'Nombre tal como apareció en el plan, para mostrar.';
COMMENT ON COLUMN "public"."meal_recipes"."data" IS 'JSON con ingredients[], steps[], macros, prep_minutes, servings, coach_tip.';

CREATE INDEX "meal_recipes_user_updated_idx"
  ON "public"."meal_recipes" USING "btree" ("user_id", "updated_at" DESC);

CREATE TRIGGER "meal_recipes_set_updated_at"
  BEFORE UPDATE ON "public"."meal_recipes"
  FOR EACH ROW EXECUTE FUNCTION "public"."tg_set_updated_at"();

ALTER TABLE "public"."meal_recipes" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own recipes"
  ON "public"."meal_recipes" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own recipes"
  ON "public"."meal_recipes" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users update own recipes"
  ON "public"."meal_recipes" FOR UPDATE
  USING ("auth"."uid"() = "user_id")
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own recipes"
  ON "public"."meal_recipes" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."meal_recipes" TO "anon";
GRANT ALL ON TABLE "public"."meal_recipes" TO "authenticated";
GRANT ALL ON TABLE "public"."meal_recipes" TO "service_role";
