# 01 · Arquitectura

## Visión general

Arena es una app móvil de fitness con coach de IA. La arquitectura tiene **tres piezas** y un principio que las gobierna:

```mermaid
graph LR
    A["📱 App Flutter<br/>(iOS / Android)"] -->|"HTTPS · GraphQL<br/>JWT en cada request"| B["⚡ Edge Function<br/>GraphQL único (Deno)"]
    B -->|SQL · RLS| C[("🐘 PostgreSQL<br/>Supabase")]
    B -->|"prompts<br/>+ visión"| D["🤖 LLM<br/>Gemini 2.5 Flash<br/>o LM Studio"]
    A -.->|OAuth| E["🔐 Supabase Auth<br/>+ Google Sign-In"]
```

| Pieza | Rol | Tecnología |
|---|---|---|
| **Cliente** | UI + reporte de hechos. No toma decisiones de negocio. | Flutter, Riverpod, go_router |
| **Backend** | Un único Edge Function que expone GraphQL. Aquí vive **toda** la lógica. | Deno, GraphQL Yoga |
| **Datos** | Postgres con Row-Level Security; el LLM para generación. | Supabase, Gemini / LM Studio |

## El principio rector: *cliente = transporte*

> **La app móvil es UI + reporte de hechos. Todas las decisiones de negocio viven en los resolvers GraphQL.**

El cliente nunca calcula calorías, no decide qué entrenamiento toca hoy, no estima macros. Solo **reporta hechos** (la fecha local del dispositivo, las reps que hizo el usuario, la foto que sacó) y **muestra** lo que el backend decide.

Ejemplos concretos de esta separación:

| El cliente reporta… | El backend decide… |
|---|---|
| `clientDate` (fecha local) | qué workout toca hoy, si es día de descanso |
| reps + peso de una serie | volumen total, streak, progreso |
| la foto de un plato (base64) | qué comida es y sus macros |
| el `recipeId` que el usuario tocó | el snapshot de macros a registrar |

**Por qué importa:** la lógica se actualiza desplegando el backend, sin re-publicar la app en las stores. Un solo lugar de verdad, testeable y versionado.

## Capas del cliente

```mermaid
graph TD
    S["screens/ — UI pura<br/>(widgets, sin lógica de red)"] --> P["providers/ — estado Riverpod<br/>(FutureProvider, AsyncNotifier)"]
    P --> R["data/&lt;dominio&gt;/ — repositorios<br/>(construyen queries, parsean respuestas)"]
    R --> N["config/env.dart — endpoint GraphQL<br/>(HTTP a la Edge Function)"]
```

- **`screens/`** — Widgets. Consumen providers y dibujan. Cero `http`/`gql` aquí.
- **`providers/`** — Estado con Riverpod. `FutureProvider` para lecturas, `AsyncNotifier` para mutaciones (que invalidan las lecturas afectadas).
- **`data/<dominio>/`** — Un par *modelo + repositorio* por dominio (`meal`, `session`, `plan`, `profile`, …). El repositorio habla GraphQL.
- **`config/env.dart`** — La URL del backend. Override en dev con `--dart-define=GRAPHQL_URL=…`.

### Dos clientes GraphQL conviviendo

| Cliente | Usado por | Por qué |
|---|---|---|
| `graphql_flutter` | `profile` (query `me`, onboarding) | Cómodo, con caché |
| **HTTP directo** (`package:http`) | `meal`, `plan`, `technique`, `coach` | Evita un timeout interno de ~5 s de `graphql_flutter`; necesario porque el LLM puede tardar 10–60 s |

> Los repositorios que invocan el LLM usan POST HTTP directo con timeout de 60 s. Ver [`meal_analysis_repository.dart`](../lib/data/meal/meal_analysis_repository.dart) como ejemplo del patrón.

## Capas del backend

```mermaid
graph TD
    I["index.ts — GraphQL Yoga<br/>extrae JWT → context"] --> SC["schema.ts — SDL<br/>(tipos, queries, mutations)"]
    I --> RE["resolvers.ts — lógica de negocio<br/>(~4.400 líneas)"]
    RE --> DB["supabase-js<br/>(consultas con RLS del usuario)"]
    RE --> LLM["llm.ts — abstracción de LLM<br/>(Gemini / OpenAI-compatible)"]
    RE --> EXT["spoonacular.ts · translation.ts<br/>allergens.ts"]
```

- **`index.ts`** — Punto de entrada. Crea el cliente Supabase con el JWT del usuario (RLS aplica solo), arma el contexto y sirve GraphQL Yoga. Un solo endpoint para todo el tráfico de negocio.
- **`schema.ts`** — El SDL (Schema Definition Language): tipos, queries y mutations. Convención: GraphQL en `camelCase`/enums `UPPER`, Postgres en `snake_case`; el mapeo se hace en los resolvers.
- **`resolvers.ts`** — Toda la lógica: validación, consultas SQL, cálculos, llamadas al LLM. Cada resolver empieza con `requireUser(ctx)`.
- **`llm.ts`** — Abstracción de proveedor de LLM (ver [02 · Backend y datos](02-backend-y-datos.md)).

## Anatomía de una request

Ejemplo: el usuario abre el tab Nutrición y se muestran sus calorías de hoy.

```mermaid
sequenceDiagram
    participant U as Usuario
    participant S as NutricionTab
    participant P as todayNutritionProvider
    participant R as MealLogRepository
    participant B as Edge Function
    participant DB as Postgres

    U->>S: abre el tab
    S->>P: watch(todayNutritionProvider)
    P->>R: fetchToday(clientDate)
    R->>B: POST /graphql { todayNutrition(clientDate) }
    Note over B: requireUser(ctx)
    B->>DB: SELECT targets del plan
    B->>DB: SELECT + SUM meal_logs de hoy
    B-->>R: { consumido, target, restante, logs }
    R-->>P: DayNutrition
    P-->>S: AsyncData → pinta tarjetas
```

El cliente solo envió un hecho (`clientDate`) y recibió una decisión ya calculada. No sumó nada.

## Autenticación y seguridad

- **Login:** Google Sign-In → Supabase Auth emite un JWT.
- **Cada request** lleva `Authorization: Bearer <jwt>` + `apikey: <publishable_key>`.
- El gateway de Supabase valida el JWT **antes** de llegar al Edge Function (`verify_jwt=true`).
- Dentro del backend, el cliente Supabase se crea con ese JWT, así las **políticas RLS** de Postgres filtran por `auth.uid()` automáticamente — defensa en profundidad.

## Stack tecnológico

| Capa | Tecnología |
|---|---|
| UI | Flutter 3.41, Material, Google Fonts, Lucide icons |
| Estado | Riverpod (`flutter_riverpod`) |
| Navegación | go_router |
| Red | `http`, `graphql_flutter`, `supabase_flutter` |
| Cámara/galería | `image_picker` |
| Backend | Deno, GraphQL Yoga |
| Base de datos | PostgreSQL (Supabase) con RLS, `pg_trgm`, `pg_cron`, `pg_net` |
| LLM | Gemini 2.5 Flash (cloud) o LM Studio / Qwen (local) — intercambiable |
| Auth | Supabase Auth + Google Sign-In |

## Decisiones de diseño clave

1. **Un único Edge Function GraphQL** en vez de muchas funciones REST: un solo endpoint, un solo deploy, un solo lugar para la lógica.
2. **El backend decide "hoy"**: el cliente reporta su fecha local; nada de timezone gymnastics en el cliente.
3. **Snapshots inmutables**: al registrar una comida o serie, se guardan los valores del momento; si la receta del catálogo cambia luego, el historial no se altera.
4. **LLM intercambiable**: el mismo código corre con Gemini cloud o con un modelo local (LM Studio) cambiando una variable de entorno. Ver [IA local por WiFi](modulos/ia-local-wifi.md).
5. **Catálogo antes que IA**: para recetas se busca primero en un catálogo curado (Spoonacular) y solo se usa el LLM para lo que aporta valor (tips, análisis de foto).
