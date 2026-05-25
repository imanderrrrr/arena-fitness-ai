-- meal_logs
--
-- Cada vez que el usuario presiona "Registrar esta comida" se crea una fila
-- acá con el snapshot de los macros que se comió. La UI de Nutrición lo suma
-- contra los targets del plan para mostrar consumo vs objetivo y recomendar
-- recetas que cubran lo que falta.
--
-- Snapshot: guardamos calorías/macros aunque la fila del catálogo cambie
-- o se borre. El recipe_id queda como referencia (SET NULL si se borra).

CREATE TABLE IF NOT EXISTS "public"."meal_logs" (
    "id" "uuid" PRIMARY KEY DEFAULT "gen_random_uuid"(),
    "user_id" "uuid" NOT NULL,
    "local_date" "date" NOT NULL,
    "recipe_id" "text",
    "recipe_name" "text" NOT NULL,
    "meal_name" "text",
    "calories" integer NOT NULL,
    "protein_g" integer NOT NULL,
    "carbs_g" integer NOT NULL,
    "fats_g" integer NOT NULL,
    "logged_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "meal_logs_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE,
    CONSTRAINT "meal_logs_recipe_id_fkey"
      FOREIGN KEY ("recipe_id") REFERENCES "public"."recipes_catalog"("id") ON DELETE SET NULL
);

ALTER TABLE "public"."meal_logs" OWNER TO "postgres";

COMMENT ON TABLE "public"."meal_logs" IS
  'Snapshot de comidas registradas por el usuario. Una fila por presión del botón "Registrar esta comida".';

CREATE INDEX "meal_logs_user_date_idx"
  ON "public"."meal_logs" ("user_id", "local_date" DESC, "logged_at" DESC);

ALTER TABLE "public"."meal_logs" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own meal logs"
  ON "public"."meal_logs" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own meal logs"
  ON "public"."meal_logs" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own meal logs"
  ON "public"."meal_logs" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."meal_logs" TO "anon";
GRANT ALL ON TABLE "public"."meal_logs" TO "authenticated";
GRANT ALL ON TABLE "public"."meal_logs" TO "service_role";
