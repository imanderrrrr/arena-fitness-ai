


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


-- Required for trigram search in match_exercise_in_catalog (RPC) and the
-- exercises_catalog_search_trgm_idx GIN index. Without this, applying the
-- migration to a fresh project fails when creating the index.
CREATE EXTENSION IF NOT EXISTS "pg_trgm";


ALTER SCHEMA "public" OWNER TO "pg_database_owner";


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE OR REPLACE FUNCTION "public"."match_exercise_in_catalog"("q" "text", "threshold" double precision DEFAULT 0.3) RETURNS TABLE("id" "text", "name" "text", "spanish_name" "text", "equipment" "text", "level" "text", "primary_muscles" "text"[], "secondary_muscles" "text"[], "instructions" "text"[], "spanish_instructions" "text"[], "spanish_primary_muscles" "text"[], "spanish_secondary_muscles" "text"[], "spanish_equipment" "text", "spanish_level" "text", "images" "text"[], "score" double precision)
    LANGUAGE "sql" STABLE
    AS $$
  select
    ec.id, ec.name, ec.spanish_name, ec.equipment, ec.level,
    ec.primary_muscles, ec.secondary_muscles, ec.instructions,
    ec.spanish_instructions, ec.spanish_primary_muscles,
    ec.spanish_secondary_muscles, ec.spanish_equipment, ec.spanish_level,
    ec.images,
    greatest(
      similarity(lower(q), lower(ec.name)),
      similarity(lower(q), lower(coalesce(ec.spanish_name, '')))
    ) as score
  from public.exercises_catalog ec
  where
    lower(q) % lower(ec.name)
    or (ec.spanish_name is not null and lower(q) % lower(ec.spanish_name))
  order by score desc
  limit 5;
$$;


ALTER FUNCTION "public"."match_exercise_in_catalog"("q" "text", "threshold" double precision) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."tg_create_profile_for_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  insert into public.profiles (id, email, full_name, avatar_url)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url'
  );
  return new;
end;
$$;


ALTER FUNCTION "public"."tg_create_profile_for_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."tg_set_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
begin
  new.updated_at = now();
  return new;
end;
$$;


ALTER FUNCTION "public"."tg_set_updated_at"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."exercise_logs" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "session_id" "uuid" NOT NULL,
    "exercise_index" integer NOT NULL,
    "exercise_name" "text" NOT NULL,
    "muscle_group" "text",
    "set_number" integer NOT NULL,
    "reps" integer NOT NULL,
    "weight_kg" numeric(6,2) DEFAULT 0 NOT NULL,
    "logged_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "exercise_logs_exercise_index_check" CHECK (("exercise_index" >= 0)),
    CONSTRAINT "exercise_logs_reps_check" CHECK (("reps" >= 0)),
    CONSTRAINT "exercise_logs_set_number_check" CHECK (("set_number" >= 1)),
    CONSTRAINT "exercise_logs_weight_kg_check" CHECK (("weight_kg" >= (0)::numeric))
);


ALTER TABLE "public"."exercise_logs" OWNER TO "postgres";


COMMENT ON TABLE "public"."exercise_logs" IS 'Logs de cada serie de cada ejercicio durante una sesión.';



CREATE TABLE IF NOT EXISTS "public"."exercise_techniques" (
    "exercise_name" "text" NOT NULL,
    "data" "jsonb" NOT NULL,
    "source" "text" DEFAULT 'gemini'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."exercise_techniques" OWNER TO "postgres";


COMMENT ON TABLE "public"."exercise_techniques" IS 'Cache de técnica/pasos/cuidados/búsqueda de video por ejercicio. Compartido entre usuarios.';



CREATE TABLE IF NOT EXISTS "public"."exercises_catalog" (
    "id" "text" NOT NULL,
    "name" "text" NOT NULL,
    "spanish_name" "text",
    "force" "text",
    "level" "text",
    "mechanic" "text",
    "equipment" "text",
    "primary_muscles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "secondary_muscles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "instructions" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "category" "text",
    "images" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "search_text" "text" GENERATED ALWAYS AS ((("lower"(COALESCE("name", ''::"text")) || ' '::"text") || "lower"(COALESCE("spanish_name", ''::"text")))) STORED,
    "spanish_instructions" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "spanish_primary_muscles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "spanish_secondary_muscles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
    "spanish_equipment" "text",
    "spanish_level" "text"
);


ALTER TABLE "public"."exercises_catalog" OWNER TO "postgres";


COMMENT ON TABLE "public"."exercises_catalog" IS 'Catálogo público de ejercicios (Free Exercise DB, ~873 entradas). Compartido, sin RLS de filas — read-only para usuarios autenticados.';



COMMENT ON COLUMN "public"."exercises_catalog"."spanish_instructions" IS 'Pasos traducidos a español (vía Google Translate, one-time).';



CREATE TABLE IF NOT EXISTS "public"."plans" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "generated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "status" "text" DEFAULT 'ready'::"text" NOT NULL,
    "error_message" "text",
    "data" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "plans_status_check" CHECK (("status" = ANY (ARRAY['generating'::"text", 'ready'::"text", 'error'::"text"])))
);


ALTER TABLE "public"."plans" OWNER TO "postgres";


COMMENT ON TABLE "public"."plans" IS 'Planes fitness generados por el coach IA. Histórico — el más reciente es el activo.';



CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "email" "text",
    "full_name" "text",
    "avatar_url" "text",
    "nickname" "text",
    "sex" "text",
    "age" smallint,
    "weight_kg" numeric(5,2),
    "height_cm" smallint,
    "activity" "text",
    "injuries" "text"[] DEFAULT ARRAY[]::"text"[],
    "injuries_note" "text",
    "health_flags" "text"[] DEFAULT ARRAY[]::"text"[],
    "health_note" "text",
    "notes" "text",
    "allergies" "text"[] DEFAULT ARRAY[]::"text"[],
    "allergies_note" "text",
    "goal" "text",
    "place" "text",
    "days_per_week" smallint,
    "coach_tone" "text",
    "onboarding_completed" boolean DEFAULT false NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "profiles_activity_check" CHECK (("activity" = ANY (ARRAY['sedentario'::"text", 'de_pie'::"text", 'fisico'::"text"]))),
    CONSTRAINT "profiles_age_check" CHECK ((("age" >= 14) AND ("age" <= 90))),
    CONSTRAINT "profiles_days_per_week_check" CHECK ((("days_per_week" >= 1) AND ("days_per_week" <= 7))),
    CONSTRAINT "profiles_height_cm_check" CHECK ((("height_cm" >= 120) AND ("height_cm" <= 230))),
    CONSTRAINT "profiles_place_check" CHECK (("place" = ANY (ARRAY['Casa'::"text", 'Gimnasio'::"text", 'Ambos'::"text"]))),
    CONSTRAINT "profiles_sex_check" CHECK (("sex" = ANY (ARRAY['Hombre'::"text", 'Mujer'::"text"]))),
    CONSTRAINT "profiles_weight_kg_check" CHECK ((("weight_kg" >= (30)::numeric) AND ("weight_kg" <= (250)::numeric)))
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


COMMENT ON TABLE "public"."profiles" IS 'Arena user profile — auth.users mirror + onboarding answers.';



CREATE TABLE IF NOT EXISTS "public"."workout_sessions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "plan_id" "uuid",
    "workout_id" "text" NOT NULL,
    "workout_name" "text" NOT NULL,
    "workout_focus" "text",
    "local_date" "date" NOT NULL,
    "started_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "completed_at" timestamp with time zone,
    "duration_seconds" integer,
    "status" "text" DEFAULT 'in_progress'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "workout_sessions_status_check" CHECK (("status" = ANY (ARRAY['in_progress'::"text", 'completed'::"text", 'abandoned'::"text"])))
);


ALTER TABLE "public"."workout_sessions" OWNER TO "postgres";


COMMENT ON TABLE "public"."workout_sessions" IS 'Sesiones de entrenamiento. local_date = "día" del usuario (lo reporta el cliente).';



ALTER TABLE ONLY "public"."exercise_logs"
    ADD CONSTRAINT "exercise_logs_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."exercise_logs"
    ADD CONSTRAINT "exercise_logs_session_id_exercise_index_set_number_key" UNIQUE ("session_id", "exercise_index", "set_number");



ALTER TABLE ONLY "public"."exercise_techniques"
    ADD CONSTRAINT "exercise_techniques_pkey" PRIMARY KEY ("exercise_name");



ALTER TABLE ONLY "public"."exercises_catalog"
    ADD CONSTRAINT "exercises_catalog_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."plans"
    ADD CONSTRAINT "plans_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."workout_sessions"
    ADD CONSTRAINT "workout_sessions_pkey" PRIMARY KEY ("id");



CREATE INDEX "exercise_logs_session_idx" ON "public"."exercise_logs" USING "btree" ("session_id", "exercise_index", "set_number");



CREATE INDEX "exercises_catalog_equipment_idx" ON "public"."exercises_catalog" USING "btree" ("equipment");



CREATE INDEX "exercises_catalog_search_trgm_idx" ON "public"."exercises_catalog" USING "gin" ("search_text" "public"."gin_trgm_ops");



CREATE INDEX "plans_user_id_generated_at_idx" ON "public"."plans" USING "btree" ("user_id", "generated_at" DESC);



CREATE INDEX "profiles_email_idx" ON "public"."profiles" USING "btree" ("email");



CREATE UNIQUE INDEX "workout_sessions_one_active_idx" ON "public"."workout_sessions" USING "btree" ("user_id") WHERE ("status" = 'in_progress'::"text");



CREATE INDEX "workout_sessions_user_local_date_idx" ON "public"."workout_sessions" USING "btree" ("user_id", "local_date" DESC);



CREATE INDEX "workout_sessions_user_started_idx" ON "public"."workout_sessions" USING "btree" ("user_id", "started_at" DESC);



CREATE OR REPLACE TRIGGER "profiles_set_updated_at" BEFORE UPDATE ON "public"."profiles" FOR EACH ROW EXECUTE FUNCTION "public"."tg_set_updated_at"();



ALTER TABLE ONLY "public"."exercise_logs"
    ADD CONSTRAINT "exercise_logs_session_id_fkey" FOREIGN KEY ("session_id") REFERENCES "public"."workout_sessions"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."plans"
    ADD CONSTRAINT "plans_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."workout_sessions"
    ADD CONSTRAINT "workout_sessions_plan_id_fkey" FOREIGN KEY ("plan_id") REFERENCES "public"."plans"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."workout_sessions"
    ADD CONSTRAINT "workout_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



CREATE POLICY "Authenticated read catalog" ON "public"."exercises_catalog" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated users insert techniques" ON "public"."exercise_techniques" FOR INSERT TO "authenticated" WITH CHECK (true);



CREATE POLICY "Authenticated users read techniques" ON "public"."exercise_techniques" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Authenticated users update techniques" ON "public"."exercise_techniques" FOR UPDATE TO "authenticated" USING (true);



CREATE POLICY "Users can insert own plans" ON "public"."plans" FOR INSERT WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users can read own plans" ON "public"."plans" FOR SELECT USING (("auth"."uid"() = "user_id"));



CREATE POLICY "Users can read own profile" ON "public"."profiles" FOR SELECT USING (("auth"."uid"() = "id"));



CREATE POLICY "Users can update own plans" ON "public"."plans" FOR UPDATE USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users can update own profile" ON "public"."profiles" FOR UPDATE USING (("auth"."uid"() = "id")) WITH CHECK (("auth"."uid"() = "id"));



CREATE POLICY "Users delete own logs" ON "public"."exercise_logs" FOR DELETE USING ((EXISTS ( SELECT 1
   FROM "public"."workout_sessions" "s"
  WHERE (("s"."id" = "exercise_logs"."session_id") AND ("s"."user_id" = "auth"."uid"())))));



CREATE POLICY "Users delete own sessions" ON "public"."workout_sessions" FOR DELETE USING (("auth"."uid"() = "user_id"));



CREATE POLICY "Users insert own logs" ON "public"."exercise_logs" FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."workout_sessions" "s"
  WHERE (("s"."id" = "exercise_logs"."session_id") AND ("s"."user_id" = "auth"."uid"())))));



CREATE POLICY "Users insert own sessions" ON "public"."workout_sessions" FOR INSERT WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Users see own logs" ON "public"."exercise_logs" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM "public"."workout_sessions" "s"
  WHERE (("s"."id" = "exercise_logs"."session_id") AND ("s"."user_id" = "auth"."uid"())))));



CREATE POLICY "Users see own sessions" ON "public"."workout_sessions" FOR SELECT USING (("auth"."uid"() = "user_id"));



CREATE POLICY "Users update own logs" ON "public"."exercise_logs" FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM "public"."workout_sessions" "s"
  WHERE (("s"."id" = "exercise_logs"."session_id") AND ("s"."user_id" = "auth"."uid"())))));



CREATE POLICY "Users update own sessions" ON "public"."workout_sessions" FOR UPDATE USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



ALTER TABLE "public"."exercise_logs" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."exercise_techniques" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."exercises_catalog" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."plans" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."workout_sessions" ENABLE ROW LEVEL SECURITY;


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";



GRANT ALL ON FUNCTION "public"."match_exercise_in_catalog"("q" "text", "threshold" double precision) TO "anon";
GRANT ALL ON FUNCTION "public"."match_exercise_in_catalog"("q" "text", "threshold" double precision) TO "authenticated";
GRANT ALL ON FUNCTION "public"."match_exercise_in_catalog"("q" "text", "threshold" double precision) TO "service_role";



GRANT ALL ON FUNCTION "public"."tg_create_profile_for_new_user"() TO "anon";
GRANT ALL ON FUNCTION "public"."tg_create_profile_for_new_user"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."tg_create_profile_for_new_user"() TO "service_role";



GRANT ALL ON FUNCTION "public"."tg_set_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."tg_set_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."tg_set_updated_at"() TO "service_role";



GRANT ALL ON TABLE "public"."exercise_logs" TO "anon";
GRANT ALL ON TABLE "public"."exercise_logs" TO "authenticated";
GRANT ALL ON TABLE "public"."exercise_logs" TO "service_role";



GRANT ALL ON TABLE "public"."exercise_techniques" TO "anon";
GRANT ALL ON TABLE "public"."exercise_techniques" TO "authenticated";
GRANT ALL ON TABLE "public"."exercise_techniques" TO "service_role";



GRANT ALL ON TABLE "public"."exercises_catalog" TO "anon";
GRANT ALL ON TABLE "public"."exercises_catalog" TO "authenticated";
GRANT ALL ON TABLE "public"."exercises_catalog" TO "service_role";



GRANT ALL ON TABLE "public"."plans" TO "anon";
GRANT ALL ON TABLE "public"."plans" TO "authenticated";
GRANT ALL ON TABLE "public"."plans" TO "service_role";



GRANT ALL ON TABLE "public"."profiles" TO "anon";
GRANT ALL ON TABLE "public"."profiles" TO "authenticated";
GRANT ALL ON TABLE "public"."profiles" TO "service_role";



GRANT ALL ON TABLE "public"."workout_sessions" TO "anon";
GRANT ALL ON TABLE "public"."workout_sessions" TO "authenticated";
GRANT ALL ON TABLE "public"."workout_sessions" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";







