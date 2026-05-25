# Informe de Preentrega — Arena

**Proyecto:** Arena — Coach fitness con Inteligencia Artificial
**Repositorio local:** `/Users/anderson/proyecto IA/flutter_arena`
**Fecha de corte:** 23 de mayo de 2026
**Autor:** Anderson Aguirre

---

## Índice

1. [Resumen ejecutivo](#1-resumen-ejecutivo)
2. [Objetivos](#2-objetivos)
3. [Alcance funcional](#3-alcance-funcional)
4. [Stack tecnológico](#4-stack-tecnológico)
5. [Arquitectura](#5-arquitectura)
6. [Modelo de datos](#6-modelo-de-datos)
7. [Módulos de la aplicación](#7-módulos-de-la-aplicación)
8. [Flujos principales](#8-flujos-principales)
9. [API GraphQL (resumen)](#9-api-graphql-resumen)
10. [Datos mock y estado actual de la BD](#10-datos-mock-y-estado-actual-de-la-bd)
11. [Entorno de desarrollo](#11-entorno-de-desarrollo)
12. [Estado actual y próximos pasos](#12-estado-actual-y-próximos-pasos)

---

## 1. Resumen ejecutivo

**Arena** es una aplicación móvil de coaching fitness personalizada cuyo
diferencial es que la generación de la rutina y el plan nutricional están
totalmente delegadas a un Large Language Model (Gemini 2.5 Flash). El
usuario completa un onboarding con sus datos (edad, peso, lesiones,
objetivo, días disponibles, etc.) y la IA construye un plan semanal
completo: 6-10 ejercicios por entrenamiento con sets/reps/descanso/alternativas,
plan nutricional con macros y sugerencias de comidas, y un mensaje del
coach personalizado en español rioplatense.

La aplicación adopta una arquitectura **client-as-transport**: la app
móvil (Flutter) es UI + reporte de hechos, y todas las decisiones de
negocio viven en resolvers GraphQL ejecutándose en una Edge Function de
Supabase. Esto deja un cliente delgado, predecible y testeable, y
concentra la complejidad (prompts, validaciones, lógica de progresión)
en un solo lugar versionado.

---

## 2. Objetivos

### 2.1 Objetivo general

Construir una aplicación móvil capaz de generar y gestionar planes de
entrenamiento y nutrición personalizados utilizando IA generativa, con
seguimiento de progreso, registro de sesiones de entrenamiento, registro
de comidas y un coach conversacional asistido.

### 2.2 Objetivos específicos

| # | Objetivo | Estado |
|---|----------|--------|
| O1 | Onboarding multi-paso que capture el perfil del usuario | Implementado |
| O2 | Generación de plan semanal completo con IA a partir del perfil | Implementado |
| O3 | Catálogo de ejercicios con técnica, músculos y videos | Implementado (873 ejercicios) |
| O4 | Catálogo de recetas con macros e ingredientes | Implementado (53 recetas) |
| O5 | Sesiones de entrenamiento con logging serie a serie | Implementado |
| O6 | Coach conversacional (chat) que puede modificar el entreno | Implementado |
| O7 | Registro de comidas con cálculo de consumido vs objetivo | Implementado |
| O8 | Tip diario del coach (cacheado por día) | Implementado |
| O9 | Confirmación de día de descanso | Implementado |
| O10 | Pre-generación semanal automatizada del plan (domingo a la noche) | **Planificado** |
| O11 | Liga / componente social entre usuarios | En diseño (pantallas presentes) |

---

## 3. Alcance funcional

La aplicación se organiza alrededor de cinco grandes ejes:

- **Perfil y Onboarding** — captura de datos personales, lesiones,
  alergias, objetivo, lugar y tono deseado del coach.
- **Plan y Rutina** — generación, visualización y ajuste del plan
  semanal, biblioteca de ejercicios, técnica con video.
- **Sesión de entrenamiento** — inicio, registro serie a serie,
  descanso entre series, finalización.
- **Nutrición** — plan nutricional, búsqueda de recetas, registro de
  comidas, sugerencias para cerrar macros del día.
- **Coach IA** — chat conversacional, tip diario, sugerencias para
  ajustar el entreno (ej: "tengo el hombro molesto").

Quedan fuera del alcance de esta preentrega: el módulo social (Liga)
funcional, pago/suscripciones, integración con wearables.

---

## 4. Stack tecnológico

### 4.1 Frontend (mobile)

| Componente | Tecnología | Versión |
|------------|------------|---------|
| Lenguaje | Dart | SDK ≥ 3.0 |
| Framework UI | Flutter | ≥ 3.10 |
| Manejo de estado | `flutter_riverpod` | ^2.5.1 |
| Navegación | `go_router` | ^14.6.2 |
| Cliente backend | `supabase_flutter` | ^2.8.0 |
| Cliente GraphQL | `graphql_flutter` | ^5.1.2 |
| Auth federado | `google_sign_in` | ^6.2.2 |
| Iconografía | `lucide_icons` | ^0.257.0 |
| Tipografía | `google_fonts` | ^6.2.1 |
| Render vectorial | `flutter_svg` | ^2.0.10 |
| Apertura de URLs | `url_launcher` | ^6.3.1 |

### 4.2 Backend (BaaS + Edge)

| Componente | Tecnología |
|------------|------------|
| Base de datos | PostgreSQL 15 (Supabase) |
| Autenticación | Supabase Auth (email + Google OAuth) |
| Edge Function runtime | Deno |
| API | GraphQL (schema-first, single endpoint `graphql`) |
| Extensiones PG | `pg_trgm` (búsqueda fuzzy de ejercicios) |
| Seguridad de filas | Row Level Security (RLS) en todas las tablas |

### 4.3 Inteligencia Artificial

| Uso | Modelo | Proveedor |
|-----|--------|-----------|
| Generación del plan semanal | `gemini-2.5-flash` | Google Generative Language API |
| Tip diario del coach | LLM local (`qwen2.5-7b-instruct` vía LM Studio en dev) / Gemini en prod | LM Studio / Google |
| Coach chat conversacional | LLM local / Gemini | LM Studio / Google |
| Técnica de ejercicio (fallback) | `gemini-2.5-flash` | Google |
| Coach tip por receta | LLM local / Gemini | LM Studio / Google |
| Traducción del catálogo EN→ES | `gemini-2.5-flash` (batch one-time) | Google |

### 4.4 Datos externos

- **Free Exercise DB** — fuente del catálogo de 873 ejercicios
  (instrucciones, equipo, músculos, imágenes).
- **Spoonacular API** — fuente del catálogo de recetas (importación
  one-shot vía script `seed-recipes.ts`).

---

## 5. Arquitectura

### 5.1 Diagrama general

```mermaid
flowchart TB
    subgraph Mobile["📱 App Móvil (Flutter)"]
        UI[Widgets / Screens]
        STATE[Riverpod Providers]
        ROUTER[go_router]
        UI --> STATE
        UI --> ROUTER
    end

    subgraph Supabase["☁️ Supabase Cloud"]
        AUTH[Supabase Auth<br/>email + Google OAuth]
        EDGE[Edge Function<br/>graphql/index.ts<br/>Deno runtime]
        DB[(PostgreSQL 15<br/>+ pg_trgm + RLS)]
        STORAGE[Storage<br/>avatares]
    end

    subgraph IA["🤖 LLMs"]
        GEMINI[Google Gemini<br/>2.5 Flash]
        QWEN[LM Studio Local<br/>Qwen 2.5 7B]
    end

    subgraph External["🌐 APIs externas"]
        SPOON[Spoonacular]
    end

    STATE -- "GraphQL queries/mutations" --> EDGE
    STATE -- "JWT auth" --> AUTH
    EDGE -- "SQL" --> DB
    EDGE -- "generatePlan, exerciseTechnique" --> GEMINI
    EDGE -- "coach chat, tip diario" --> QWEN
    EDGE -- "seed catálogo (one-shot)" --> SPOON
    AUTH -.- DB

    classDef mobile fill:#4FC3F7,stroke:#0277BD,color:#000
    classDef cloud fill:#81C784,stroke:#2E7D32,color:#000
    classDef ai fill:#FFB74D,stroke:#E65100,color:#000
    classDef ext fill:#BA68C8,stroke:#4A148C,color:#fff

    class UI,STATE,ROUTER mobile
    class AUTH,EDGE,DB,STORAGE cloud
    class GEMINI,QWEN ai
    class SPOON ext
```

### 5.2 Principio rector: *client-as-transport*

> La app móvil es **UI + reporte de hechos**, no toma decisiones de
> negocio. Todas las decisiones viven en los resolvers GraphQL.

**Implicancias prácticas:**

- El cliente reporta `clientDate` (YYYY-MM-DD según el reloj del
  dispositivo); el backend decide qué workout corresponde a ese día,
  cuál es el siguiente, cuántos completó esta semana, etc.
- El cliente no calcula peso sugerido, no decide si es día de descanso,
  no resuelve "qué entreno toca hoy". Esos campos son derivados en
  resolvers (`PlanData.today`, `PlanData.upcoming`, `PlanData.weekStatus`).
- Validaciones de negocio (ej: una sola sesión `in_progress` por usuario)
  se hacen vía constraints SQL y se reflejan como errores GraphQL
  tipados (`SESSION_ALREADY_ACTIVE`, `WORKOUT_NOT_FOUND`, etc.).

---

## 6. Modelo de datos

### 6.1 Diagrama ER (tablas principales)

```mermaid
erDiagram
    profiles ||--o{ plans : "tiene"
    profiles ||--o{ workout_sessions : "registra"
    profiles ||--o{ meal_logs : "registra"
    profiles ||--o{ saved_recipes : "marca"
    profiles ||--o{ daily_coach_tips : "recibe"
    profiles ||--o{ rest_day_confirmations : "confirma"
    profiles ||--o{ coach_chat_messages : "chatea"
    profiles ||--o{ workout_adjustments : "ajusta"
    profiles ||--o{ meal_recipes : "cachea"

    plans ||--o{ workout_sessions : "origina"
    workout_sessions ||--o{ exercise_logs : "contiene"

    recipes_catalog ||--o{ saved_recipes : "es_marcada"
    recipes_catalog ||--o{ meal_logs : "snapshot"

    exercises_catalog }o--o{ exercise_techniques : "match_trigram"

    profiles {
        uuid id PK
        text email
        text full_name
        text nickname
        text sex
        int age
        numeric weight_kg
        int height_cm
        text activity
        text_array injuries
        text_array health_flags
        text_array allergies
        text goal
        text place
        int days_per_week
        text coach_tone
        bool onboarding_completed
    }

    plans {
        uuid id PK
        uuid user_id FK
        jsonb data
        text status
        text error_message
        timestamptz created_at
    }

    workout_sessions {
        uuid id PK
        uuid user_id FK
        uuid plan_id FK
        text workout_id
        text workout_name
        date local_date
        timestamptz started_at
        timestamptz completed_at
        int duration_seconds
        text status
    }

    exercise_logs {
        uuid id PK
        uuid session_id FK
        int exercise_index
        text exercise_name
        text muscle_group
        int set_number
        int reps
        numeric weight_kg
    }

    exercises_catalog {
        text id PK
        text name
        text spanish_name
        text equipment
        text level
        text_array primary_muscles
        text_array instructions
        text_array images
    }

    recipes_catalog {
        text id PK
        text title
        int calories
        int protein_g
        text_array ingredients
        text_array steps
    }
```

### 6.2 Inventario de tablas

| Tabla | Filas actuales | Propósito |
|-------|----------------|-----------|
| `profiles` | 1 | Espejo de `auth.users` + respuestas del onboarding |
| `plans` | 4 | Histórico de planes generados (JSONB) |
| `workout_sessions` | 1 | Sesiones de entrenamiento iniciadas/completadas |
| `exercise_logs` | 7 | Logs por serie (reps × peso) |
| `exercise_techniques` | 17 | Cache de técnica generada/extraída por ejercicio |
| `exercises_catalog` | **873** | Catálogo Free Exercise DB (compartido, read-only) |
| `meal_recipes` | 2 | Cache de recetas detalladas generadas por LLM |
| `recipes_catalog` | **53** | Catálogo curado de recetas (Spoonacular) |
| `saved_recipes` | 1 | Favoritos del usuario |
| `daily_coach_tips` | 2 | Tip del día (1 por user + fecha) |
| `rest_day_confirmations` | 1 | Confirmaciones de descanso (1 por user + fecha) |
| `meal_logs` | 1 | Snapshot de comidas registradas |
| `coach_chat_messages` | 1 | Conversación con la Coach IA |
| `workout_adjustments` | 0 | Ajustes aprobados desde el chat al entreno del día |

**Total de migraciones:** 8 archivos, ordenadas cronológicamente desde
`20260521223830_initial_schema.sql` hasta `20260523193211_coach_chat.sql`.

---

## 7. Módulos de la aplicación

### 7.1 Mapa de módulos

```mermaid
flowchart LR
    subgraph App["Arena App"]
        ROOT[main.dart]

        subgraph Auth["🔐 Auth"]
            WELCOME[WelcomeScreen]
            ONB1[Step1 — Sobre vos]
            ONB2[Step2 — Salud]
            ONB3[Step3 — Más datos]
            ONB4[Step4 — Coach]
            LOAD[PlanLoading]
            READY[PlanReady]
        end

        subgraph Main["🏠 Main Shell — 5 tabs"]
            INICIO[Inicio]
            RUTINA[Rutina]
            NUTRICION[Nutrición]
            LIGA[Liga]
            PERFIL[Perfil]
        end

        subgraph Workout["🏋 Workout"]
            BIBLIO[Biblioteca ejercicios]
            ACTIVE[Ejercicio activo]
            REST[Descanso entre series]
            TECNICA[Ver técnica + video]
            COMPLETE[Sesión completa]
            CALENDARIO[Calendario]
            PROGRESO[Progreso]
            HISTORIAL[Historial rutinas]
            AJUSTAR[Ajustar rutina]
            CAMBIAR[Cambiar ejercicio]
        end

        subgraph Nutrition["🥗 Nutrición"]
            REGISTRAR[Registrar comida]
            BUSCAR[Buscar alimento]
            DETALLE[Detalle receta]
            SUGERENCIAS[Sugerencias coach]
            GUARDADAS[Recetas guardadas]
        end

        subgraph Coach["💬 Coach IA"]
            CHAT[Coach Chat]
        end

        subgraph Edit["✏️ Editar Perfil"]
            ED_DATOS[Datos]
            ED_SOBRE[Sobre vos]
            ED_CUIDADO[Cuidado personal]
            ED_ALIM[Alimentación]
            ED_COACH[Entrenamiento + Coach]
        end
    end

    ROOT --> Auth
    Auth --> Main
    Main --> Workout
    Main --> Nutrition
    Main --> Coach
    Main --> Edit
```

### 7.2 Estructura del proyecto Flutter

```
flutter_arena/
├── lib/
│   ├── main.dart
│   ├── theme.dart
│   ├── config/
│   │   └── env.dart                  # URLs y anon key de Supabase
│   ├── routing/
│   │   └── app_router.dart           # go_router + redirección por estado
│   ├── data/                         # Repositorios + queries GraphQL
│   │   ├── auth/  coach/  graphql/  meal/  plan/
│   │   ├── profile/  rest/  session/  technique/
│   ├── providers/                    # 10 archivos Riverpod
│   │   ├── auth_providers.dart
│   │   ├── coach_chat_providers.dart
│   │   ├── coach_providers.dart
│   │   ├── meal_log_providers.dart
│   │   ├── meal_providers.dart
│   │   ├── plan_providers.dart
│   │   ├── profile_providers.dart
│   │   ├── rest_providers.dart
│   │   ├── session_providers.dart
│   │   └── technique_providers.dart
│   ├── screens/
│   │   ├── welcome_screen.dart
│   │   ├── onboarding_intro_screen.dart
│   │   ├── onboarding/   (7 pantallas)
│   │   ├── main/         (5 tabs + shell)
│   │   ├── workout/     (13 pantallas)
│   │   ├── nutrition/    (9 pantallas)
│   │   ├── coach/        (1 pantalla — chat)
│   │   ├── liga/         (4 pantallas)
│   │   └── edit/         (5 pantallas — edición del perfil)
│   └── widgets/                      # Componentes compartidos
└── supabase/
    ├── config.toml
    ├── migrations/      (8 archivos SQL)
    └── functions/graphql/
        ├── index.ts                  # Apollo Server / GraphQL handler
        ├── schema.ts                 # SDL completo
        ├── resolvers.ts              # Toda la lógica de negocio (~130 KB)
        ├── llm.ts                    # Adaptador LM Studio / Gemini
        ├── allergens.ts              # Compatibilidad de alérgenos
        ├── spoonacular.ts            # Cliente del seed de recetas
        └── translation.ts            # Traductor batch EN→ES
```

### 7.3 Conteo de pantallas y providers

| Categoría | Cantidad |
|-----------|----------|
| Pantallas de onboarding | 7 |
| Tabs principales | 5 |
| Pantallas de workout | 13 |
| Pantallas de nutrición | 9 |
| Pantallas de coach | 1 |
| Pantallas de liga | 4 |
| Pantallas de edición de perfil | 5 |
| **Total pantallas (sin contar welcome)** | **44** |
| Providers Riverpod | 10 |

---

## 8. Flujos principales

### 8.1 Onboarding y generación del plan

```mermaid
sequenceDiagram
    actor U as Usuario
    participant A as App Flutter
    participant SA as Supabase Auth
    participant GQL as Edge GraphQL
    participant DB as PostgreSQL
    participant G as Gemini 2.5 Flash

    U->>A: Tap "Continuar con Google"
    A->>SA: signInWithOAuth(google)
    SA-->>A: session + JWT
    A->>GQL: query { me { profile } }
    GQL->>DB: SELECT profiles WHERE id=auth.uid()
    DB-->>GQL: row (onboarding_completed=false)
    GQL-->>A: Me
    A->>U: Pantalla Onboarding Step1..Step4

    loop por cada paso
        U->>A: Completa datos
        A->>GQL: mutation updateOnboarding(input)
        GQL->>DB: UPDATE profiles
    end

    U->>A: Finalizar onboarding
    A->>GQL: mutation completeOnboarding
    A->>GQL: mutation generatePlan
    GQL->>DB: SELECT profile
    GQL->>G: POST /v1beta/.../generateContent<br/>(prompt + responseSchema JSON)
    G-->>GQL: JSON estructurado del plan
    GQL->>DB: INSERT plans (data JSONB, status='ready')
    GQL-->>A: Plan
    A->>U: PlanReadyScreen → /home
```

### 8.2 Sesión de entrenamiento

```mermaid
sequenceDiagram
    actor U as Usuario
    participant A as App
    participant GQL as Edge GraphQL
    participant DB as PostgreSQL

    U->>A: Tab Rutina → "Empezar entrenamiento"
    A->>GQL: mutation startSession(workoutId, clientDate)
    GQL->>DB: INSERT workout_sessions (status=in_progress)
    Note over DB: Unique index parcial<br/>impide 2 sesiones activas
    DB-->>GQL: session row
    GQL-->>A: WorkoutSession

    loop por cada serie
        U->>A: Registra reps + kg
        A->>GQL: mutation logSet(...)
        GQL->>DB: UPSERT exercise_logs<br/>(session_id, ex_index, set_number)
    end

    U->>A: "Finalizar sesión"
    A->>GQL: mutation completeSession(sessionId)
    GQL->>DB: UPDATE status=completed,<br/>duration_seconds calculado server-side
    GQL-->>A: WorkoutSession actualizada
```

### 8.3 Coach chat con acción aplicable

```mermaid
sequenceDiagram
    actor U as Usuario
    participant A as App
    participant GQL as Edge GraphQL
    participant LLM as Qwen / Gemini
    participant DB as PostgreSQL

    U->>A: "Hoy tengo el hombro molesto"
    A->>GQL: mutation sendCoachMessage(clientDate, content)
    GQL->>DB: INSERT coach_chat_messages (role=user)
    GQL->>DB: SELECT profile + plan + workout hoy<br/>+ últimos N mensajes
    GQL->>LLM: prompt(perfil, contexto, mensaje)
    LLM-->>GQL: response + action JSON<br/>(type='swap_exercise', summary, details)
    GQL->>DB: INSERT coach_chat_messages (role=assistant, action_json)
    GQL-->>A: CoachMessage con action
    A->>U: Muestra mensaje + botón "Aplicar"
    U->>A: Tap "Aplicar"
    A->>GQL: mutation applyCoachAction(messageId, clientDate)
    GQL->>DB: UPSERT workout_adjustments<br/>(user_id, local_date)
    GQL-->>A: true
```

---

## 9. API GraphQL (resumen)

### 9.1 Queries (18)

```graphql
me                                  # Usuario + perfil
myPlan                              # Último plan ready
myActiveSession                     # Sesión en curso (si hay)
myHistory(limit)                    # Últimas N sesiones
mySessionsBetween(start, end)       # Rango de fechas
session(id)                         # Por ID (si es del user)
mySessionStats(clientDate)          # Streak, semana, volumen
exerciseTechnique(workoutId, idx)   # Pasos + video + imágenes
mealRecipe(suggestion)              # (DEPRECATED) por nombre
recipesForMeal(meal, kcal, limit)   # Filtrado por alérgenos
mealRecipeById(id)                  # Detalle de receta + tip
mySavedRecipes                      # Favoritas
dailyCoachTip(clientDate)           # Tip del día
myRestConfirmations                 # Fechas confirmadas
todayNutrition(clientDate)          # Consumido vs target
recipesForRemaining(clientDate, n)  # Cerrar macros del día
myCoachMessages(limit)              # Historial del chat
```

### 9.2 Mutations (16)

```graphql
updateOnboarding(input)             # Patch parcial del perfil
completeOnboarding                  # Marca onboarding terminado
generatePlan                        # ★ Llama Gemini → INSERT plans
startSession(input)                 # Inicia entreno
logSet(input)                       # UPSERT serie (idempotente)
completeSession(id)                 # Marca terminada
abandonSession(id)                  # Marca abandonada
saveRecipe(recipeId)                # Favorito
unsaveRecipe(recipeId)              # Quitar favorito
confirmRestDay(clientDate)          # Confirma descanso
unconfirmRestDay(clientDate)        # Quita confirmación
logMeal(date, recipeId, mealName)   # Registra comida
removeMealLog(id)                   # Borra log
sendCoachMessage(date, content)     # ★ Chat → LLM → INSERT mensaje
applyCoachAction(msgId, date)       # Aplica ajuste sugerido
clearCoachChat                      # Borra historial
_adminTranslateExerciseCatalog      # Admin only — batch EN→ES
```

---

## 10. Datos mock y estado actual de la BD

### 10.1 Conteo de filas (snapshot del 23/05/2026)

| Tabla | Filas |
|-------|-------|
| `exercises_catalog` | **873** |
| `recipes_catalog` | **53** |
| `exercise_techniques` (cache) | 17 |
| `plans` | 4 |
| `exercise_logs` | 7 |
| `daily_coach_tips` | 2 |
| `meal_recipes` (cache) | 2 |
| `workout_sessions` | 1 |
| `profiles` | 1 |
| `coach_chat_messages` | 1 |
| `meal_logs` | 1 |
| `saved_recipes` | 1 |
| `rest_day_confirmations` | 1 |
| `workout_adjustments` | 0 |

### 10.2 Ejemplo real — Plan generado por Gemini

A continuación se muestra un extracto **real** del último plan
`status='ready'` insertado en `public.plans` (recortado por brevedad).
Esto es el JSON exacto que devuelve `generatePlan` y que se materializa
en la UI.

```jsonc
{
  "summary": {
    "headline": "Transformación Pura: ¡Ganancia Muscular al Estilo Argento, Bro!",
    "motivation": "Vamos a meterle duro y construir ese físico que buscás, sin excusas pero con cabeza.",
    "daily_calories": 2220,
    "weekly_workouts": 4
  },
  "coach": {
    "tone": "Directo y exigente",
    "opening_message": "Mirá, bro, tenés un objetivo claro y eso me gusta. Pero acá no hay magia, solo laburo duro y bien hecho. Tus límites los conozco, así que vamos a entrenar con cabeza, respetando ese hombro y cuidando el corazón, ¿se entiende? ¡A meterle con todo!"
  },
  "weekly_schedule": [
    { "day": "Lunes",     "workout_id": "TSA", "rest_day": false, "notes": "Empezamos la semana con todo. Calentá bien ese hombro." },
    { "day": "Martes",    "workout_id": null,  "rest_day": true,  "notes": "Día de descanso activo o total. Recuperá energías." },
    { "day": "Miércoles", "workout_id": "TI",  "rest_day": false, "notes": "A darle con las piernas, bro. ¡Fuerza!" },
    { "day": "Jueves",    "workout_id": "TSB", "rest_day": false, "notes": "Otro día de tren superior, enfocado en volumen y técnica." },
    { "day": "Viernes",   "workout_id": null,  "rest_day": true,  "notes": "Descanso merecido. Preparate para el finde." },
    { "day": "Sábado",    "workout_id": "FB",  "rest_day": false, "notes": "Full body para terminar la semana con buena intensidad." },
    { "day": "Domingo",   "workout_id": null,  "rest_day": true,  "notes": "Día libre para relajar y recuperarte al 100%." }
  ],
  "workouts": [
    {
      "id": "TSA",
      "name": "Tren Superior A",
      "focus": "Pecho, Espalda, Bíceps",
      "duration_min": 60,
      "exercises": [
        {
          "name": "Press de Banca con Mancuernas",
          "muscle_group": "Pecho",
          "sets": 3,
          "reps": "8-12",
          "rest_seconds": 90,
          "technique_notes": "Controlá el movimiento, no bajes demasiado si sentís molestia en el hombro.",
          "alternatives": ["Press Inclinado con Mancuernas", "Flexiones"]
        },
        {
          "name": "Remo con Barra",
          "muscle_group": "Espalda",
          "sets": 3,
          "reps": "8-12",
          "rest_seconds": 90,
          "alternatives": ["Remo con Mancuerna", "Remo en Máquina"]
        }
        // ... 5 ejercicios más (Aperturas, Jalón, Press Cerrado, Curl, Face Pulls)
      ]
    }
    // ... 3 workouts más: TI (Tren Inferior), TSB, FB (Full Body)
  ],
  "nutrition": {
    "daily_calories": 2220,
    "protein_g": 126,
    "carbs_g": 290,
    "fats_g": 62,
    "meals": [
      { "name": "Desayuno", "calories": 450, "suggestions": ["Avena con leche vegetal, proteína en polvo, frutos rojos y nueces."] },
      { "name": "Almuerzo", "calories": 650, "suggestions": ["Pollo a la plancha, arroz integral, ensalada con aceite de oliva.", "Lentejas con vegetales."] },
      { "name": "Merienda", "calories": 300, "suggestions": ["Batido de proteína con banana y mantequilla de maní."] },
      { "name": "Cena",     "calories": 700, "suggestions": ["Lomo a la plancha, batata asada, brócoli al vapor.", "Salmón con quinoa."] },
      { "name": "Snack Opcional", "calories": 120, "suggestions": ["Un puñado de almendras.", "Una fruta mediana."] }
    ]
  }
}
```

> **Observación de diseño**: El plan se almacena tal cual en una columna
> `jsonb` (`plans.data`). Esto permite evolucionar el formato sin
> migraciones, pero exige que los resolvers (`PlanData.today`,
> `weekStatus`, etc.) validen presencia de campos al leer.

### 10.3 Catálogo de ejercicios — distribución

- **Total:** 873 ejercicios
- **Con traducción al español:** 630 (243 pendientes)
- **Equipos distintos:** 12 (barbell, dumbbell, machine, cable,
  body only, kettlebells, bands, etc.)
- **Niveles distintos:** 3 (beginner, intermediate, expert)

---

## 11. Entorno de desarrollo

### 11.1 Requisitos

| Herramienta | Versión |
|-------------|---------|
| Flutter SDK | ≥ 3.10 |
| Dart SDK | ≥ 3.0 |
| Xcode (iOS) | última estable |
| Android Studio / SDK | API ≥ 24 |
| Deno | ≥ 1.40 (para Edge Function local) |
| Supabase CLI | ≥ 1.150 |
| LM Studio | última (opcional, para LLM local en dev) |

### 11.2 Variables de entorno y secretos

**Cliente (Flutter)** — pasadas vía `--dart-define`:
- `SUPABASE_URL` — URL del proyecto (prod o local)
- `SUPABASE_ANON_KEY` — clave pública del proyecto

**Edge Function** — `supabase/functions/.env.local`:
- `SUPABASE_URL`
- `GEMINI_API_KEY` — Google Generative Language
- `LLM_BASE_URL` — `http://localhost:1234/v1` (LM Studio)
- `LLM_MODEL` — `qwen2.5-7b-instruct`
- `SPOONACULAR_API_KEY` — solo para el script de seed

### 11.3 Comandos comunes

```bash
# Flutter
flutter pub get
flutter run -d <device> \
  --dart-define=SUPABASE_URL=https://vxqniyzyadnkpktzzfdt.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon_key>

# Edge Function en local apuntando a BD remota (sin Docker)
./scripts/dev-llm-backend.sh

# Migraciones
supabase migration up
supabase db reset

# Scripts auxiliares
deno run -A scripts/seed-recipes.ts
deno run -A scripts/catalog-stats.ts
deno run -A scripts/check-plan-detail.ts
```

### 11.4 Proyecto Supabase

- **Project ref:** `vxqniyzyadnkpktzzfdt`
- **URL pública:** `https://vxqniyzyadnkpktzzfdt.supabase.co`
- **Región:** South America (sa-east-1)

---

## 12. Estado actual y próximos pasos

### 12.1 Estado al cierre de la preentrega

- Schema completo en producción (8 migraciones aplicadas).
- Catálogos cargados: 873 ejercicios + 53 recetas.
- API GraphQL completa: 18 queries + 16 mutations.
- App Flutter con 44 pantallas funcionales.
- Plan generado por IA validado end-to-end (4 planes en BD).
- Coach chat con acciones aplicables al entreno del día.
- Registro de comidas con cálculo de macros restantes.

### 12.2 Backlog priorizado

| Prioridad | Tema | Notas |
|-----------|------|-------|
| Alta | Pre-generación semanal (domingo a la noche) | Job vía `pg_cron` + Edge Function que mire historial de la semana y genere el plan N+1. Permite usar tool use sin penalty de latencia. |
| Alta | Acoplar plan a `exercises_catalog` | Pasarle a Gemini una shortlist filtrada por `place` + `level` + lesiones para garantizar match 1:1 contra el catálogo (chau fallback a `callGeminiTechnique`). |
| Media | Zona horaria por usuario | Agregar `timezone` a `profiles` para que el cron disparen en el "domingo 22hs local". |
| Media | Push notifications | Notificar el lunes a las 8am local cuando el nuevo plan está listo. |
| Media | Liga / componente social | Pantallas ya diseñadas, falta backend (rooms, ranking, invitaciones). |
| Baja | Terminar traducción del catálogo | 243 ejercicios pendientes — corre `_adminTranslateExerciseCatalog`. |
| Baja | Métricas y observabilidad | Logs estructurados de las llamadas a Gemini (latencia, tokens, error rate). |

### 12.3 Decisiones de arquitectura pendientes

1. **Tool use para coach chat vs. one-shot con contexto**:
   actualmente el chat hace un one-shot con historial reciente en el
   prompt. Migrar a tool use (`search_exercises`, `get_exercise_detail`)
   permitiría respuestas más precisas a preguntas abiertas.
2. **Progresión semana a semana**: cómo leer
   `workout_sessions` + `exercise_logs` para que el plan N+1 ajuste
   peso/volumen automáticamente.
3. **Estrategia de fallback**: si el cron falla, ¿generar on-demand al
   abrir la app el lunes? (Sí — diseño actual lo permite porque
   `generatePlan` sigue disponible.)

---

*Documento generado el 23/05/2026 — Arena (Coach fitness con IA)*
