# 02 · Backend y base de datos

## El Edge Function único

Todo el tráfico de negocio pasa por **un solo** Edge Function de Supabase que sirve GraphQL. No hay una constelación de endpoints REST: una función, un deploy, un lugar para la lógica.

```
supabase/functions/graphql/
├── index.ts          # Punto de entrada: GraphQL Yoga + contexto (JWT)
├── schema.ts         # SDL: tipos, queries, mutations
├── resolvers.ts      # Toda la lógica de negocio (~4.400 líneas)
├── llm.ts            # Abstracción de proveedor de LLM
├── spoonacular.ts    # Ingesta de recetas del catálogo
├── translation.ts    # Traducción EN→ES de recetas (LLM)
├── allergens.ts      # Detección/partición de alérgenos
└── deno.json         # Import map (graphql, graphql-yoga, supabase-js)
```

### `index.ts` — entrada y contexto

```mermaid
graph LR
    REQ["Request<br/>Authorization: Bearer JWT"] --> GW["Gateway Supabase<br/>verify_jwt=true"]
    GW --> YOGA["GraphQL Yoga"]
    YOGA --> CTX["context()<br/>crea supabase-js con el JWT<br/>resuelve el user"]
    CTX --> RES["resolvers"]
```

Cada request crea un cliente `supabase-js` **con el JWT del usuario**, de modo que las políticas RLS de Postgres filtran por `auth.uid()` automáticamente. El `context` expone `{ supabase, user, bearerToken }` a todos los resolvers.

### `resolvers.ts` — la lógica

- Cada resolver empieza con `requireUser(ctx)` (lanza `UNAUTHENTICATED` si no hay sesión).
- Convención de nombres: GraphQL `camelCase`/enums `UPPER` ↔ Postgres `snake_case`. El mapeo se hace acá (`mapProfileRow`, `mapMealLogRow`, …).
- Helpers de fecha: el cliente manda `clientDate` (YYYY-MM-DD local); el backend decide "hoy" sin timezone gymnastics.

## Abstracción de LLM (`llm.ts`)

Una sola función `callLLM({ prompt, schema, images?, temperature, taskName })` que elige el proveedor por variables de entorno, **sin que los resolvers sepan cuál es**:

```mermaid
graph TD
    C["callLLM(opts)"] --> Q{"¿LLM_BASE_URL?"}
    Q -->|sí| O["OpenAI-compatible<br/>(LM Studio / Ollama / Groq)<br/>response_format: json_schema"]
    Q -->|no| G["Gemini 2.5 Flash<br/>responseSchema"]
    O --> R["JSON validado"]
    G --> R
```

- **Salida estructurada:** el LLM siempre devuelve JSON que respeta un `schema` (subset de OpenAPI). Nada de parsear texto libre.
- **Multimodal:** `opts.images` agrega imágenes (Gemini `inline_data` / OpenAI `image_url`). Lo usa el [análisis de comida por foto](modulos/analisis-comida-foto.md).
- **Intercambiable:** el mismo código corre con Gemini cloud o un modelo local. Ver [IA local por WiFi](modulos/ia-local-wifi.md).

## Modelo de datos

```mermaid
erDiagram
    "auth.users" ||--|| profiles : "trigger crea"
    "auth.users" ||--o{ plans : tiene
    "auth.users" ||--o{ workout_sessions : registra
    workout_sessions ||--o{ exercise_logs : contiene
    "auth.users" ||--o{ meal_logs : registra
    recipes_catalog ||--o{ meal_logs : "snapshot (opcional)"
    "auth.users" ||--o{ saved_recipes : guarda
    recipes_catalog ||--o{ saved_recipes : referida
    "auth.users" ||--o{ coach_chat_messages : conversa
    coach_chat_messages ||--o| workout_adjustments : aplica
    "auth.users" ||--o{ daily_coach_tips : "1 por día"
    "auth.users" ||--o{ rest_day_confirmations : "1 por día"

    profiles {
        uuid id PK
        text email
        text nickname
        text sex
        int age
        text goal
        bool onboarding_completed
    }
    plans {
        uuid id PK
        jsonb data
        text status
        date week_start_date
    }
    workout_sessions {
        uuid id PK
        text workout_id
        date local_date
        text status
    }
    meal_logs {
        uuid id PK
        text recipe_id "nullable = ad-hoc"
        text recipe_name
        int calories
        int protein_g
    }
    recipes_catalog {
        text id PK
        text name_es
        int calories_per_serving
        text[] allergens
    }
```

### Tablas principales

| Tabla | Rol | Migración |
|---|---|---|
| `profiles` | Datos del usuario (onboarding). Creada por trigger al registrarse. | `…223830_initial_schema` |
| `plans` | Plan semanal generado por IA (JSON). 1 por semana. | `…210000_weekly_plan_schema` |
| `workout_sessions` + `exercise_logs` | Sesiones de entrenamiento y series registradas. | `…223830_initial_schema` |
| `meal_logs` | Comidas registradas (snapshot de macros). `recipe_id` nullable para ad-hoc. | `…181556_meal_logs` |
| `recipes_catalog` | Catálogo curado de recetas (Spoonacular) con macros y alérgenos. | `…001047_recipes_catalog` |
| `saved_recipes` | Favoritos del usuario (M:N). | `…022218_saved_recipes` |
| `coach_chat_messages` + `workout_adjustments` | Chat con la Coach IA y ajustes aplicados al entreno. | `…193211_coach_chat` |
| `daily_coach_tips` | Tip diario cacheado por (user, día). | `…184004_daily_coach_tips` |
| `rest_day_confirmations` | Días de descanso confirmados. | `…025548_rest_day_confirmations` |
| `exercise_techniques` | Caché de técnicas de ejercicio (compartida). | `…230000_exercise_shortlist` |

### Row-Level Security

Todas las tablas de usuario tienen RLS habilitado: el usuario solo accede a sus propias filas (`auth.uid() = user_id`). El catálogo (`recipes_catalog`, `exercise_techniques`) es read-only para autenticados y se escribe vía `service_role` (seed scripts). Defensa en profundidad: aunque un resolver tuviera un bug, RLS impide leer datos ajenos.

### Trigger de creación de perfil

Un trigger `on_auth_user_created` ejecuta `tg_create_profile_for_new_user()`, que inserta una fila en `profiles` copiando `id`, `email`, `full_name`, `avatar_url` desde `auth.users` cuando alguien se registra.

> ⚠️ **Nota de mantenimiento:** este trigger existe en la base pero **no está en las migraciones del repo**. Conviene agregarlo a una migración para reproducibilidad (si se recrea la base desde cero, los usuarios nuevos no tendrían perfil). Usuarios creados antes del trigger pueden quedar sin perfil — se corrigen con un backfill desde `auth.users`.

## Deploy

El backend se despliega con la CLI de Supabase (lee los archivos del repo):

```bash
supabase functions deploy graphql --project-ref <project-ref>
```

- `verify_jwt=true` → el gateway valida el JWT antes de la función.
- Secrets necesarios (Edge Functions → Secrets): `GEMINI_API_KEY` (o `LLM_BASE_URL` para local) y `SUPABASE_SERVICE_ROLE_KEY`.
- Cada deploy crea una nueva versión inmutable; el rollback es volver a una versión anterior.

## Cómo agregar un feature de backend

1. **Schema** (`schema.ts`): agregá el tipo/mutation/query al SDL.
2. **Resolver** (`resolvers.ts`): implementá la lógica (empezá con `requireUser`).
3. **Validá**: `deno check index.ts` (tipos) y que el schema componga.
4. **Deploy**: `supabase functions deploy graphql`.
5. **Cliente**: agregá el modelo + repositorio + provider + UI.

Este fue exactamente el camino del [análisis de comida por foto](modulos/analisis-comida-foto.md).
