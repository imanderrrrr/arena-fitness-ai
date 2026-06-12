# Arena — Fitness coach con IA

App de fitness donde un coach de IA arma planes semanales personalizados, ajusta
ejercicios según lesiones reportadas por chat, y aprende de las sesiones que el
usuario completa.

## Capturas

**Onboarding e inicio**

<p>
  <img src="flutter_arena/docs/capturas/01-bienvenida.png" width="220" alt="Bienvenida">
  <img src="flutter_arena/docs/capturas/02-onboarding-intro.png" width="220" alt="Onboarding">
  <img src="flutter_arena/docs/capturas/03-inicio.png" width="220" alt="Inicio">
</p>

**Entrenamiento**

<p>
  <img src="flutter_arena/docs/capturas/10-rutina.png" width="220" alt="Rutina del día">
  <img src="flutter_arena/docs/capturas/11-ejercicio-activo.png" width="220" alt="Ejercicio activo">
  <img src="flutter_arena/docs/capturas/12-descanso.png" width="220" alt="Descanso">
</p>

<p>
  <img src="flutter_arena/docs/capturas/13-ver-cambiar-ejercicios.png" width="220" alt="Ver y cambiar ejercicios">
  <img src="flutter_arena/docs/capturas/14-tecnica.png" width="220" alt="Técnica del ejercicio">
</p>

**Nutrición — análisis de comida por foto (LLM)**

<p>
  <img src="flutter_arena/docs/capturas/20-nutricion-sugerencias.png" width="220" alt="Sugerencias de nutrición">
  <img src="flutter_arena/docs/capturas/21-nutricion-terminar-dia.png" width="220" alt="Cierre del día">
</p>

<p>
  <img src="flutter_arena/docs/capturas/22-registrar-comida.png" width="220" alt="Registrar comida">
  <img src="flutter_arena/docs/capturas/23-registrar-galeria.png" width="220" alt="Registrar desde galería">
  <img src="flutter_arena/docs/capturas/24-analizando.png" width="220" alt="Analizando con IA">
</p>

<p>
  <img src="flutter_arena/docs/capturas/25-revision.png" width="220" alt="Revisión del análisis">
  <img src="flutter_arena/docs/capturas/26-comida-registrada.png" width="220" alt="Comida registrada">
</p>

**Coach IA · Liga · Perfil**

<p>
  <img src="flutter_arena/docs/capturas/30-coach-chat.png" width="220" alt="Chat con el coach IA">
  <img src="flutter_arena/docs/capturas/40-liga.png" width="220" alt="Liga">
  <img src="flutter_arena/docs/capturas/41-invitar-liga.png" width="220" alt="Invitar a la liga">
  <img src="flutter_arena/docs/capturas/50-perfil.png" width="220" alt="Perfil">
</p>

## Stack

| Capa | Tecnología |
|---|---|
| App móvil | Flutter + Riverpod + go_router |
| Backend | Supabase Edge Function (Deno) — un solo endpoint GraphQL |
| BD | Postgres (Supabase) con RLS, `pg_cron`, `pg_net`, `pg_trgm` |
| LLM | LM Studio (Qwen 2.5 7B local) o Gemini 2.5 Flash (cloud) — intercambiable |
| Catálogo de ejercicios | Free Exercise DB (873 ejercicios, traducidos al español) |
| Catálogo de recetas | Spoonacular |

## Principio de arquitectura

**Client as transport**: la app móvil es UI + reporte de hechos. **Todas** las
decisiones de negocio (qué workout toca hoy, qué ejercicios elegir, cuándo
regenerar el plan) viven en resolvers GraphQL del backend. El cliente nunca
inventa estado.

## Cómo correrlo local

### 1. Backend Edge Function

```bash
cd flutter_arena
cp supabase/functions/.env.example supabase/functions/.env.local
# Rellená los valores en .env.local (Supabase keys, LLM, etc.)

./scripts/dev-llm-backend.sh
# → http://127.0.0.1:8000/graphql
```

Requiere [Deno](https://deno.com/) instalado (`brew install deno`).

### 2. LM Studio (opcional, para Qwen local)

Bajar [LM Studio](https://lmstudio.ai/), cargar `qwen2.5-7b-instruct`, arrancar
servidor en `http://localhost:1234`. Si no querés LLM local, comentá
`LLM_BASE_URL` en `.env.local` y agregá `GEMINI_API_KEY` para usar Gemini cloud.

### 3. App Flutter

```bash
cd flutter_arena
flutter pub get
flutter run -d <device> --dart-define=GRAPHQL_URL=http://127.0.0.1:8000/graphql
```

## Estructura

```
.
├── flutter_arena/              # App móvil
│   ├── lib/                    # Código Dart
│   │   ├── data/               # Repos + modelos
│   │   ├── providers/          # Riverpod providers
│   │   ├── screens/            # Pantallas (onboarding, main tabs, workout, etc.)
│   │   ├── routing/            # go_router config
│   │   └── widgets/            # Componentes compartidos
│   ├── supabase/
│   │   ├── functions/graphql/  # El Edge Function único
│   │   │   ├── index.ts        # GraphQL Yoga entry
│   │   │   ├── schema.ts       # Type defs
│   │   │   ├── resolvers.ts    # Toda la lógica de negocio
│   │   │   └── llm.ts          # Abstracción provider LLM
│   │   ├── functions/enqueue_weekly_plans/   # Cron worker: elige usuarios
│   │   ├── functions/process_plan_jobs/      # Cron worker: genera planes con tool use
│   │   └── migrations/         # SQL migrations versionadas
│   └── scripts/                # Helpers (dev-llm-backend.sh, seed-recipes.ts, etc.)
└── README.md
```

## Generación del plan — dos modos

| Modo | Cuándo | LLM ve | Latencia |
|---|---|---|---|
| **On-demand** (onboarding / botón "Regenerar") | Cuando el usuario lo pide | Perfil + shortlist pre-filtrada del catálogo (~125 ejercicios) | 30s-2min (Qwen local) |
| **Cron semanal** (domingo 23hs hora del usuario) | Background, pre-generación de la semana siguiente | Perfil + tool use (search_exercises, read_user_history_summary, read_recent_adjustments) | 1-5min, no importa porque corre dormido |

Ambos modos guardan el plan en `plans` con `generation_source` distinto para
trazabilidad. Una red de seguridad (`sanitizeExercises`) reemplaza cualquier
ejercicio cuyo `catalog_id` no exista contra el catálogo real, así el plan
siempre tiene ejercicios verdaderos aunque el LLM alucine.

## Activación del cron en producción

Después de aplicar migraciones:

1. **Dashboard → Project Settings → Vault**: crear secret `service_role_key`
   con el valor del SUPABASE_SERVICE_ROLE_KEY.
2. **Edge Functions → Secrets**: setear `GEMINI_API_KEY` (opcional, si querés
   fallback cloud) y `SUPABASE_SERVICE_ROLE_KEY`.
3. Deploy:
   ```bash
   supabase functions deploy graphql              --project-ref <ref>
   supabase functions deploy enqueue_weekly_plans --project-ref <ref>
   supabase functions deploy process_plan_jobs    --project-ref <ref>
   ```
4. **SQL Editor**: `SELECT public.schedule_weekly_plan_jobs();` (una sola vez).

## Seguridad — qué NO compartir

- `flutter_arena/supabase/functions/.env.local` (excluido del repo)
- `SUPABASE_SERVICE_ROLE_KEY` (bypassea RLS — solo backend)
- `SPOONACULAR_API_KEY` (paga, free tier limitado)
- `GEMINI_API_KEY` (cuota personal)

La `SUPABASE_ANON_KEY` y los Google OAuth client IDs en `lib/config/env.dart`
**sí** son públicos por diseño — están protegidos por RLS y por la consola de
Google respectivamente.
