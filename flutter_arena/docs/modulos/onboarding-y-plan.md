# 📋 Módulo: Onboarding y Plan

> **Estado:** ✅ Producción · **Tipo:** alta de usuario + generación de plan con IA.

## Propósito

Recoger los datos del usuario en 4 pasos y generar su **plan semanal** (entrenamiento + nutrición) con el LLM. Luego, el plan alimenta los tabs de Rutina y Nutrición; el backend decide qué toca "hoy" a partir de la fecha local.

| Onboarding (intro) | Home / Inicio (con plan) |
|---|---|
| ![Onboarding](../capturas/02-onboarding-intro.png) | ![Inicio](../capturas/03-inicio.png) |

## Onboarding

### Pantallas (`lib/screens/onboarding/`)

| Pantalla | Recoge |
|---|---|
| `onboarding_intro_screen.dart` | Intro. |
| `step1_about_you.dart` | Sexo, edad, peso, altura, actividad. |
| `step2_health.dart` | Lesiones, condiciones de salud, notas. |
| `step3_more.dart` | Notas al coach, alergias, restricciones. |
| `step4_coach.dart` | Nickname, objetivo, lugar, días/semana, tono del coach. → "Crear mi plan". |
| `plan_loading_screen.dart` | Dispara `generatePlan` (LLM, ~30–60 s) con mensajes rotativos. |
| `plan_ready_screen.dart` | Resumen del plan. → `completeOnboarding` → Home. |
| `plan_error_screen.dart` | Error de generación, con reintento. |

### Estado

El borrador vive **en memoria** (`lib/state/onboarding_draft.dart`, `onboardingDraftProvider`) durante los 4 pasos; recién al final se persiste con `updateOnboarding`. `currentProfileProvider` expone el perfil ya guardado.

### Backend

| Operación | Qué hace |
|---|---|
| `updateOnboarding(input)` | PATCH del perfil (ignora campos null). |
| `completeOnboarding` | Marca `onboarding_completed = true`. |
| `generatePlan(targetWeekStart?, source?)` | Arma shortlist de ejercicios, llama al LLM, sanea y guarda el plan en `plans`. |

## Plan

### Pantalla y estado

| Pieza | Rol |
|---|---|
| `screens/main/rutina_tab.dart` | Hub: workout de hoy (o descanso), stats de la semana, próximos entrenamientos, accesos rápidos. |
| `currentPlanWithTodayProvider` | Plan + `today`/`upcoming`/`weekStatus` (derivados que calcula el backend con `clientDate`). |
| `todayWorkoutProvider`, `upcomingWorkoutsProvider`, `weekStatusProvider` | Atajos derivados. |

### Datos (`lib/data/plan/plan.dart`)

```
Plan      { id, generatedAt, status, data: PlanData }
PlanData  { summary, weeklySchedule[], workouts[], nutrition, coach,
            today(clientDate), upcoming(clientDate), weekStatus(clientDate) }
PlanWorkout { id, name, focus, durationMin, exercises[] }
PlanNutrition { dailyCalories, proteinG, carbsG, fatsG, meals[] }
```

### Backend

| Operación | Qué hace |
|---|---|
| `currentPlan(clientDate)` / `myPlan` | Plan vigente; si no existe lo genera on-demand (el usuario nunca queda sin plan). |
| `today` / `upcoming` / `weekStatus` | Campos derivados: el backend mapea `weeklySchedule` contra la fecha local y cruza con las sesiones completadas. |

## Base de datos

| Tabla | Contenido |
|---|---|
| `profiles` | Datos del usuario. Creada por trigger al registrarse (ver [02 · Backend y datos](../02-backend-y-datos.md)). |
| `plans` | Plan semanal en JSON. 1 `ready` por `(user, week_start_date)`. |
| `plan_generation_jobs` | Cola para la generación semanal por cron. |

## Flujo completo

```mermaid
graph TD
    A["Login (primera vez)"] --> B["Onboarding 4 pasos<br/>(draft en memoria)"]
    B --> C["'Crear mi plan'<br/>updateOnboarding"]
    C --> D["plan_loading<br/>generatePlan (LLM 30-60s)"]
    D --> E["plan_ready<br/>resumen"]
    E --> F["completeOnboarding<br/>onboarding_completed=true"]
    F --> G["Home + Rutina/Nutrición<br/>(plan vigente)"]
```

> **Nota operativa:** un usuario sin fila en `profiles` (trigger que no corrió) queda bloqueado en la pantalla de login, porque el backend devuelve `PROFILE_MISSING` y el router no puede decidir a dónde ir. Se corrige con un backfill de perfiles desde `auth.users`.
