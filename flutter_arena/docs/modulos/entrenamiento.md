# 🏋️ Módulo: Entrenamiento

> **Estado:** ✅ Producción · **Tipo:** ciclo completo de sesión de entrenamiento.

## Propósito

Gestionar el ciclo de entrenamiento de punta a punta: empezar una sesión, registrar cada serie (reps + peso), descansar con temporizador, completar la sesión, y consultar técnica, historial, progreso y calendario. Fiel al principio *cliente = transporte*: el usuario reporta reps y peso; el backend calcula volumen, streak y progreso.

| Tab Rutina | Sesión activa | Descanso | Técnica |
|---|---|---|---|
| ![Rutina](../capturas/10-rutina.png) | ![Serie](../capturas/11-ejercicio-activo.png) | ![Descanso](../capturas/12-descanso.png) | ![Técnica](../capturas/14-tecnica.png) |

## Pantallas (`lib/screens/workout/`)

| Pantalla | Rol |
|---|---|
| `exercise_active_screen.dart` | Sesión activa: inicia con `startSession`, registra series con `logSet`, navega entre ejercicios, cierra con `completeSession`. |
| `exercise_rest_screen.dart` | Descanso con temporizador entre series + frases motivacionales. |
| `session_complete_screen.dart` | Resumen post-sesión: volumen total, series, duración, tip del coach. |
| `ver_tecnica_screen.dart` | Técnica del ejercicio (pasos, cuidados, video). Carga vía `exerciseTechniqueProvider`. |
| `cambiar_ejercicio_screen.dart` / `ver_cambiar_ejercicios_screen.dart` | Cambiar un ejercicio por una alternativa. |
| `biblioteca_ejercicios_screen.dart` | Catálogo de ejercicios con búsqueda. |
| `historial_rutinas_screen.dart` | Últimas sesiones (completed + abandoned). |
| `progreso_screen.dart` | Stats semanales: completados, volumen, streak. |
| `calendario_screen.dart` | Estado de los 7 días (completado/próximo/descanso). |

## Estado (`lib/providers/`)

| Provider | Expone |
|---|---|
| `activeSessionProvider` | La sesión `in_progress`, o `null`. |
| `sessionHistoryProvider` | Últimas 30 sesiones. |
| `sessionStatsProvider` | `SessionStats` (streak, volumen, completados/semana). |
| `sessionByIdProvider(id)` | Sesión por id (pantalla de resumen). |
| `exerciseTechniqueProvider({workoutId, exerciseIndex})` | Técnica cacheada server-side. |
| `restConfirmationNotifierProvider(clientDate)` | Confirmar/desconfirmar día de descanso. |

## Datos (`lib/data/session/`, `technique/`, `rest/`)

```
WorkoutSession { id, workoutId, workoutName, localDate, status,
                 logs: [ExerciseLog], totalSets, totalVolumeKg }
ExerciseLog   { exerciseIndex, exerciseName, muscleGroup, setNumber, reps, weightKg }
SessionStats  { streak, weekCompletedCount, weekTotalPlanned, thisWeekVolumeKg }
ExerciseTechnique { steps[], warnings[], musclesWorked[], videoSearchQuery, imageUrls[], coachTip }
```

## Backend (operaciones y resolvers en `resolvers.ts`)

| Operación | Tipo | Qué hace |
|---|---|---|
| `myActiveSession` | Query | Sesión `in_progress` del usuario + sus logs. |
| `myHistory(limit)` | Query | Sesiones completadas/abandonadas. |
| `mySessionStats(clientDate)` | Query | Calcula streak y stats de la semana. |
| `exerciseTechnique(workoutId, exerciseIndex)` | Query | Caché o genera técnica con el LLM. |
| `startSession(input)` | Mutation | Crea la sesión. Constraint: solo 1 `in_progress` a la vez. |
| `logSet(input)` | Mutation | UPSERT de una serie por `(session, exercise, set)`. |
| `completeSession(id)` | Mutation | Marca completed y calcula `duration_seconds`. |
| `confirmRestDay` / `unconfirmRestDay` | Mutation | Confirmar día de descanso (idempotente). |

## Base de datos

| Tabla | Contenido |
|---|---|
| `workout_sessions` | Una fila por sesión. Índice único parcial: 1 `in_progress` por usuario. |
| `exercise_logs` | Series registradas (UPSERT por `session_id, exercise_index, set_number`). |
| `exercise_techniques` | Caché compartida de técnicas por nombre de ejercicio. |
| `rest_day_confirmations` | Días de descanso confirmados por el usuario. |

## Flujo de usuario

```mermaid
graph TD
    A["Rutina → 'Empezar entrenamiento'"] --> B["startSession<br/>(crea workout_session)"]
    B --> C["Ejercicio N<br/>ingresar reps + peso"]
    C --> D["'Completar serie'<br/>logSet (UPSERT)"]
    D --> E{"¿más series?"}
    E -->|sí| F["Descanso<br/>(temporizador)"] --> C
    E -->|no| G{"¿más ejercicios?"}
    G -->|sí| C
    G -->|no| H["completeSession<br/>(calcula duración + volumen)"]
    H --> I["Resumen<br/>+ tip del coach"]
```
