-- coach_chat_messages + workout_adjustments
--
-- Habilitan que el usuario hable con la Coach IA (Qwen 2.5 7B vía LM Studio)
-- y que las recomendaciones se apliquen al entrenamiento de hoy.
--
-- coach_chat_messages: persiste la conversación turno por turno. Cada fila
-- es un mensaje (role=user|assistant). Cuando el assistant propone un cambio
-- al plan de hoy, se guarda como action_json (estructura libre por ahora).
--
-- workout_adjustments: ajustes propuestos por la IA y aprobados por el user
-- ("Aplicar"). Una fila por (user_id, local_date) — si el user aplica una
-- nueva sugerencia el mismo día, sobrescribe la anterior.

CREATE TABLE IF NOT EXISTS "public"."coach_chat_messages" (
    "id" "uuid" PRIMARY KEY DEFAULT "gen_random_uuid"(),
    "user_id" "uuid" NOT NULL,
    "role" "text" NOT NULL,
    "content" "text" NOT NULL,
    "action_json" "jsonb",
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "coach_chat_messages_role_check"
      CHECK ("role" IN ('user', 'assistant', 'system')),
    CONSTRAINT "coach_chat_messages_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE
);

ALTER TABLE "public"."coach_chat_messages" OWNER TO "postgres";

COMMENT ON TABLE "public"."coach_chat_messages" IS
  'Conversación turno por turno con la Coach IA. action_json es opcional, presente cuando el assistant propone ajustar el entreno.';

CREATE INDEX "coach_chat_messages_user_created_idx"
  ON "public"."coach_chat_messages" ("user_id", "created_at" DESC);

ALTER TABLE "public"."coach_chat_messages" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own chat messages"
  ON "public"."coach_chat_messages" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own chat messages"
  ON "public"."coach_chat_messages" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own chat messages"
  ON "public"."coach_chat_messages" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."coach_chat_messages" TO "anon";
GRANT ALL ON TABLE "public"."coach_chat_messages" TO "authenticated";
GRANT ALL ON TABLE "public"."coach_chat_messages" TO "service_role";


-- ─── workout_adjustments ──────────────────────────────────────────

CREATE TABLE IF NOT EXISTS "public"."workout_adjustments" (
    "user_id" "uuid" NOT NULL,
    "local_date" "date" NOT NULL,
    "action_type" "text" NOT NULL,
    "summary" "text" NOT NULL,
    "details" "text",
    "source_message_id" "uuid",
    "created_at" timestamp with time zone NOT NULL DEFAULT "now"(),
    CONSTRAINT "workout_adjustments_pkey" PRIMARY KEY ("user_id", "local_date"),
    CONSTRAINT "workout_adjustments_user_id_fkey"
      FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE,
    CONSTRAINT "workout_adjustments_source_message_id_fkey"
      FOREIGN KEY ("source_message_id")
        REFERENCES "public"."coach_chat_messages"("id") ON DELETE SET NULL
);

ALTER TABLE "public"."workout_adjustments" OWNER TO "postgres";

COMMENT ON TABLE "public"."workout_adjustments" IS
  'Ajustes aprobados por el usuario para el entrenamiento de UNA fecha local. PK compuesta evita duplicados.';

ALTER TABLE "public"."workout_adjustments" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own adjustments"
  ON "public"."workout_adjustments" FOR SELECT
  USING ("auth"."uid"() = "user_id");

CREATE POLICY "Users insert own adjustments"
  ON "public"."workout_adjustments" FOR INSERT
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users update own adjustments"
  ON "public"."workout_adjustments" FOR UPDATE
  USING ("auth"."uid"() = "user_id")
  WITH CHECK ("auth"."uid"() = "user_id");

CREATE POLICY "Users delete own adjustments"
  ON "public"."workout_adjustments" FOR DELETE
  USING ("auth"."uid"() = "user_id");

GRANT ALL ON TABLE "public"."workout_adjustments" TO "anon";
GRANT ALL ON TABLE "public"."workout_adjustments" TO "authenticated";
GRANT ALL ON TABLE "public"."workout_adjustments" TO "service_role";
