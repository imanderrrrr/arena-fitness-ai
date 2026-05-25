-- saved_recipes
--
-- Favoritos del usuario: marca recetas del catálogo para acceso rápido
-- desde la pantalla /nutrition/recetas.
--
-- PK compuesta (user_id, recipe_id) → idempotente: el mismo user no puede
-- marcar la misma receta dos veces. Cascada a `recipes_catalog` por si
-- alguna vez removemos una receta del catálogo.

CREATE TABLE IF NOT EXISTS "public"."saved_recipes" (
    "user_id" "uuid" NOT NULL,
    "recipe_id" "text" NOT NULL,
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),

    CONSTRAINT "saved_recipes_pkey" PRIMARY KEY ("user_id", "recipe_id"),
    CONSTRAINT "saved_recipes_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE,
    CONSTRAINT "saved_recipes_recipe_id_fkey"
      FOREIGN KEY ("recipe_id") REFERENCES "public"."recipes_catalog"("id") ON DELETE CASCADE
);

ALTER TABLE "public"."saved_recipes" OWNER TO "postgres";

COMMENT ON TABLE "public"."saved_recipes" IS
  'Favoritos: recetas del catálogo marcadas por cada user. Idempotente por PK compuesta.';

-- Index para listar "mis favoritos ordenados por fecha".
CREATE INDEX "saved_recipes_user_created_idx"
  ON "public"."saved_recipes" ("user_id", "created_at" DESC);

-- ─── RLS ───────────────────────────────────────────────────
ALTER TABLE "public"."saved_recipes" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own saved"
  ON "public"."saved_recipes" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own saved"
  ON "public"."saved_recipes" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own saved"
  ON "public"."saved_recipes" FOR DELETE
  USING ("auth"."uid"() = "user_id");

-- ─── Grants ────────────────────────────────────────────────
GRANT ALL ON TABLE "public"."saved_recipes" TO "anon";
GRANT ALL ON TABLE "public"."saved_recipes" TO "authenticated";
GRANT ALL ON TABLE "public"."saved_recipes" TO "service_role";
