-- rest_day_confirmations
--
-- Registra cuándo el usuario tocó "Confirmar descanso" en el tab Inicio.
-- Persiste por (user_id, local_date) para que cerrar/abrir la app no
-- pierda el estado de descanso confirmado.

CREATE TABLE IF NOT EXISTS "public"."rest_day_confirmations" (
    "user_id" "uuid" NOT NULL,
    "local_date" "date" NOT NULL,
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "rest_day_confirmations_pkey" PRIMARY KEY ("user_id", "local_date"),
    CONSTRAINT "rest_day_confirmations_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE
);

ALTER TABLE "public"."rest_day_confirmations" OWNER TO "postgres";

COMMENT ON TABLE "public"."rest_day_confirmations" IS
  'Días en los que el usuario confirmó su descanso. Idempotente por PK compuesta.';

CREATE INDEX "rest_day_confirmations_user_date_idx"
  ON "public"."rest_day_confirmations" ("user_id", "local_date" DESC);

ALTER TABLE "public"."rest_day_confirmations" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own rest confirmations"
  ON "public"."rest_day_confirmations" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own rest confirmations"
  ON "public"."rest_day_confirmations" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own rest confirmations"
  ON "public"."rest_day_confirmations" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."rest_day_confirmations" TO "anon";
GRANT ALL ON TABLE "public"."rest_day_confirmations" TO "authenticated";
GRANT ALL ON TABLE "public"."rest_day_confirmations" TO "service_role";
