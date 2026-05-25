-- daily_coach_tips
--
-- Tip diario del coach generado on-demand con LLM (Qwen local). Persistido
-- por (user_id, local_date) para que un mismo día siempre devuelva la misma
-- frase aunque el usuario reinicie la app varias veces.
--
-- El reset es natural: al pasar a un nuevo `local_date` el cache miss
-- dispara una nueva generación. Sin TTL ni jobs.

CREATE TABLE IF NOT EXISTS "public"."daily_coach_tips" (
    "user_id" "uuid" NOT NULL,
    "local_date" "date" NOT NULL,
    "tip" "text" NOT NULL,
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "daily_coach_tips_pkey" PRIMARY KEY ("user_id", "local_date"),
    CONSTRAINT "daily_coach_tips_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE
);

ALTER TABLE "public"."daily_coach_tips" OWNER TO "postgres";

COMMENT ON TABLE "public"."daily_coach_tips" IS
  'Tip diario del coach generado por LLM. Cache por (user, local_date) — un solo tip por día.';

-- Index para listar histórico ordenado por fecha (debugging / futuro UI).
CREATE INDEX "daily_coach_tips_user_date_idx"
  ON "public"."daily_coach_tips" ("user_id", "local_date" DESC);

-- ─── RLS ───────────────────────────────────────────────────
ALTER TABLE "public"."daily_coach_tips" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own tips"
  ON "public"."daily_coach_tips" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own tips"
  ON "public"."daily_coach_tips" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own tips"
  ON "public"."daily_coach_tips" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."daily_coach_tips" TO "anon";
GRANT ALL ON TABLE "public"."daily_coach_tips" TO "authenticated";
GRANT ALL ON TABLE "public"."daily_coach_tips" TO "service_role";
