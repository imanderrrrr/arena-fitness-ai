// GraphQL schema (SDL) for the Arena backend.
//
// Conventions:
//   - GraphQL uses camelCase; the Postgres DB uses snake_case.
//   - Mapping between DB rows ↔ GraphQL is done in resolvers.ts.
//   - Enums in GraphQL are UPPER_CASE; DB stores the human-readable string
//     ('Hombre', 'sedentario', 'Casa', etc).
export const typeDefs = /* GraphQL */ `
  enum Sex { HOMBRE MUJER }
  enum Activity { SEDENTARIO DE_PIE FISICO }
  enum TrainingPlace { CASA GIMNASIO AMBOS }

  type Profile {
    id: ID!
    email: String
    fullName: String
    avatarUrl: String

    nickname: String
    sex: Sex
    age: Int
    weightKg: Float
    heightCm: Int
    activity: Activity

    injuries: [String!]!
    injuriesNote: String
    healthFlags: [String!]!
    healthNote: String

    notes: String
    allergies: [String!]!
    allergiesNote: String

    goal: String
    place: TrainingPlace
    daysPerWeek: Int
    coachTone: String

    onboardingCompleted: Boolean!
    createdAt: String!
    updatedAt: String!
  }

  type Me {
    id: ID!
    email: String!
    profile: Profile!
  }

  input OnboardingInput {
    nickname: String
    sex: Sex
    age: Int
    weightKg: Float
    heightCm: Int
    activity: Activity
    injuries: [String!]
    injuriesNote: String
    healthFlags: [String!]
    healthNote: String
    notes: String
    allergies: [String!]
    allergiesNote: String
    goal: String
    place: TrainingPlace
    daysPerWeek: Int
    coachTone: String
  }

  # ─── Plan ──────────────────────────────────────────────────
  type Plan {
    id: ID!
    generatedAt: String!
    status: String!
    errorMessage: String
    data: PlanData
    """Lunes (YYYY-MM-DD) de la semana al que aplica este plan. NULL para planes legacy."""
    weekStartDate: String
    """'onboarding' | 'weekly_cron' | 'manual_regen'. NULL para legacy."""
    generationSource: String
  }

  type PlanData {
    summary: PlanSummary!
    weeklySchedule: [PlanDay!]!
    workouts: [PlanWorkout!]!
    nutrition: PlanNutrition!
    coach: PlanCoach!

    """
    Campos derivados — el cliente reporta su fecha local (YYYY-MM-DD)
    y el backend decide qué workout/estado corresponde. No se almacenan;
    se calculan a partir de weeklySchedule + workouts.
    """
    today(clientDate: String!): TodaySnapshot!
    upcoming(clientDate: String!, limit: Int = 2): [UpcomingSnapshot!]!
    weekStatus(clientDate: String!): [WeekDayStatus!]!
  }

  type TodaySnapshot {
    """Nombre del día en español, ej: 'Martes'."""
    day: String!
    """Inicial del día, ej: 'M' (martes), 'X' (miércoles)."""
    dayShort: String!
    """Índice 0-6 (Lunes=0, Domingo=6)."""
    dayIndex: Int!
    isRestDay: Boolean!
    """Null si rest day o no hay entrada en el schedule."""
    workout: PlanWorkout
    notes: String
    """ID de la sesión in_progress de hoy, si existe."""
    activeSessionId: ID
    """ID de la sesión completada hoy, si existe."""
    completedSessionId: ID
  }

  type UpcomingSnapshot {
    day: String!
    """Cuántos días desde hoy (1 = mañana, 2 = pasado mañana...)."""
    daysFromNow: Int!
    workout: PlanWorkout!
    notes: String
  }

  type WeekDayStatus {
    day: String!
    dayShort: String!
    dayIndex: Int!
    isRestDay: Boolean!
    isToday: Boolean!
    isPast: Boolean!
    """Null si es rest day."""
    workout: PlanWorkout
    """¿Hubo sesión completada para este día (local_date) en la semana actual?"""
    isCompleted: Boolean!
    """ID de la sesión completada en este día, si la hay."""
    sessionId: ID
  }

  # ─── Workout sessions ──────────────────────────────────────
  type WorkoutSession {
    id: ID!
    planId: ID
    workoutId: String!
    workoutName: String!
    workoutFocus: String
    localDate: String!
    startedAt: String!
    completedAt: String
    durationSeconds: Int
    status: String!
    logs: [ExerciseLog!]!
    """Cantidad de series registradas."""
    totalSets: Int!
    """Suma de reps × peso de todas las series."""
    totalVolumeKg: Float!
  }

  type ExerciseLog {
    id: ID!
    exerciseIndex: Int!
    exerciseName: String!
    muscleGroup: String
    setNumber: Int!
    reps: Int!
    weightKg: Float!
    loggedAt: String!
  }

  type SessionStats {
    """Días consecutivos con sesión completada (hoy o ayer cuenta como vivo)."""
    streak: Int!
    """Sesiones completadas esta semana (Lun-Dom según clientDate)."""
    weekCompletedCount: Int!
    """Workouts planificados esta semana (no-rest days en el plan)."""
    weekTotalPlanned: Int!
    """Sesiones completadas históricas."""
    totalSessions: Int!
    """Minutos totales acumulados."""
    totalDurationMinutes: Int!
    """Volumen total esta semana (suma reps × kg)."""
    thisWeekVolumeKg: Float!
  }

  input StartSessionInput {
    workoutId: String!
    clientDate: String!
  }

  input LogSetInput {
    sessionId: ID!
    exerciseIndex: Int!
    exerciseName: String!
    muscleGroup: String
    setNumber: Int!
    reps: Int!
    weightKg: Float!
  }

  type ExerciseTechnique {
    exerciseName: String!
    muscleGroup: String!
    equipment: String
    level: String
    sets: Int!
    reps: String!
    restSeconds: Int!
    steps: [String!]!
    warnings: [String!]!
    musclesWorked: [String!]!
    """URL directa a un video de YouTube (puede ser null)."""
    videoUrl: String
    """Query de búsqueda en YouTube que el cliente puede abrir."""
    videoSearchQuery: String!
    """URLs absolutas de imágenes del catálogo (animación 2-frame). Vacío si no hubo match."""
    imageUrls: [String!]!
    """'catalog' si los datos vienen del catálogo Free Exercise DB, 'gemini' si fueron generados."""
    source: String!
    """Tip personalizado del coach para este ejercicio (siempre IA)."""
    coachTip: String!
  }

  # ─── Meal recipes (Gemini on-demand) ──────────────────────
  type MealIngredient {
    name: String!
    """Cantidad como string libre (ej: '160 g', '1 cda', 'al gusto')."""
    quantity: String!
  }

  type MealRecipe {
    """ID estable de la receta (ej: 'spoonacular:756814'). null para recetas legacy generadas por LLM."""
    id: ID
    """Nombre de la sugerencia tal como apareció en el plan."""
    title: String!
    """Minutos estimados de preparación."""
    prepMinutes: Int!
    """Porciones que rinde la receta."""
    servings: Int!
    calories: Int!
    proteinG: Int!
    carbsG: Int!
    fatsG: Int!
    ingredients: [MealIngredient!]!
    steps: [String!]!
    """Tip personalizado del coach según el perfil (objetivo, alergias, etc)."""
    coachTip: String!
    """'catalog', 'spoonacular', o 'gemini' (legacy)."""
    source: String!
    """URL de la imagen (si la fuente la provee)."""
    imageUrl: String
    """True si el usuario marcó esta receta como favorita."""
    isSaved: Boolean!
  }

  """
  Versión liviana de una receta — solo lo necesario para la lista de
  sugerencias en el tab Nutrición (sin ingredientes ni pasos).
  """
  type RecipeSummary {
    id: ID!
    title: String!
    calories: Int!
    proteinG: Int!
    carbsG: Int!
    fatsG: Int!
    prepMinutes: Int!
    imageUrl: String
  }

  type PlanSummary {
    headline: String!
    motivation: String!
    dailyCalories: Int!
    weeklyWorkouts: Int!
  }

  type PlanDay {
    day: String!
    workoutId: String
    restDay: Boolean!
    notes: String
  }

  type PlanWorkout {
    id: String!
    name: String!
    focus: String!
    durationMin: Int!
    exercises: [PlanExercise!]!
  }

  type PlanExercise {
    name: String!
    """ID del ejercicio en el catálogo (exercises_catalog). Permite match 1:1 sin trigram. NULL si el LLM no lo eligió del catálogo."""
    catalogId: String
    muscleGroup: String!
    sets: Int!
    reps: String!
    restSeconds: Int!
    techniqueNotes: String
    alternatives: [String!]!
    """Peso sugerido en kg, calculado por la IA según peso corporal + nivel. 0 si es bodyweight."""
    suggestedWeightKg: Float
  }

  type PlanNutrition {
    dailyCalories: Int!
    proteinG: Int!
    carbsG: Int!
    fatsG: Int!
    meals: [PlanMeal!]!
  }

  type PlanMeal {
    name: String!
    calories: Int!
    suggestions: [String!]!
  }

  type PlanCoach {
    tone: String!
    openingMessage: String!
  }

  # ─── Coach IA chat ───────────────────────────────────────
  type CoachMessage {
    id: ID!
    """'user' o 'assistant'."""
    role: String!
    content: String!
    """ISO timestamp."""
    createdAt: String!
    """Acción propuesta por la IA, presente solo en mensajes role='assistant' que sugieren modificar el entreno de hoy."""
    action: CoachAction
  }

  type CoachAction {
    """Tipo semántico: 'adjust_workout' | 'reduce_volume' | 'swap_exercise' | 'extra_rest'."""
    type: String!
    """Descripción corta (1 línea) que el botón muestra al usuario antes de aplicar."""
    summary: String!
    """Detalle largo: qué cambiar exactamente. Texto libre que la IA produce."""
    details: String
    """¿El usuario ya aplicó esta acción? (workout_adjustments tiene una fila para hoy con source_message_id == este id)."""
    isApplied: Boolean!
  }

  # ─── Meal logging ────────────────────────────────────────
  type MealLog {
    id: ID!
    """ID estable de la receta del catálogo. null si la receta fue borrada del catálogo."""
    recipeId: String
    """Nombre de la receta tal como estaba al momento de registrarla (snapshot)."""
    recipeName: String!
    """Comida del plan a la que se asoció (Desayuno, Almuerzo, etc). Puede ser null."""
    mealName: String
    calories: Int!
    proteinG: Int!
    carbsG: Int!
    fatsG: Int!
    """ISO timestamp del momento exacto en que se registró."""
    loggedAt: String!
  }

  """
  Estado nutricional del día para el usuario: targets del plan + suma de
  los meal_logs de hoy + lo que falta para llegar al objetivo.
  """
  type DayNutrition {
    """Fecha local (YYYY-MM-DD) sobre la que se calculó."""
    date: String!

    caloriesConsumed: Int!
    caloriesTarget: Int!
    """max(0, target - consumed). Si superó el objetivo es 0."""
    caloriesRemaining: Int!

    proteinConsumed: Int!
    proteinTarget: Int!
    proteinRemaining: Int!

    carbsConsumed: Int!
    carbsTarget: Int!
    carbsRemaining: Int!

    fatsConsumed: Int!
    fatsTarget: Int!
    fatsRemaining: Int!

    """Logs del día, ordenados por logged_at desc (más reciente primero)."""
    logs: [MealLog!]!
  }

  # ─── Análisis de comida por foto (Gemini Vision) ─────────
  """Confianza del modelo al estimar la comida de una foto."""
  enum MealAnalysisConfidence { ALTA MEDIA BAJA }

  """Un componente identificado dentro del plato (ej: 'Pechuga de pollo')."""
  type MealComponent {
    name: String!
    """Cantidad estimada como texto libre (ej: '160 g', '1 taza')."""
    quantity: String!
    """Calorías aproximadas que aporta este componente a la porción."""
    calories: Int!
  }

  """
  Resultado de analizar una foto de comida con visión. NO se persiste nada:
  es una estimación efímera que el usuario revisa/corrige antes de registrar
  vía logCustomMeal. Los macros son TOTALES de la porción visible.
  """
  type MealAnalysis {
    """False si la foto no contiene comida (persona, objeto, paisaje, etc)."""
    isFood: Boolean!
    """Nombre corto del plato en español (ej: 'Milanesa con puré')."""
    dishName: String!
    """Porción estimada como texto (ej: '1 plato · ~350 g')."""
    portionDescription: String!
    confidence: MealAnalysisConfidence!
    calories: Int!
    proteinG: Int!
    carbsG: Int!
    fatsG: Int!
    """Desglose de los componentes principales del plato (máx. 6)."""
    components: [MealComponent!]!
  }

  type Query {
    """The currently authenticated user + their profile."""
    me: Me!

    """
    DEPRECATED: usar currentPlan(clientDate). Latest ready plan del usuario
    sin importar la semana. Se mantiene por retrocompatibilidad con clientes
    viejos hasta que migren.
    """
    myPlan: Plan

    """
    Plan vigente para la semana del cliente. Devuelve el plan cuyo
    week_start_date = lunes de la semana de clientDate. Si no existe (cron
    falló, usuario nuevo, primera vez), genera uno on-demand y lo devuelve.
    El usuario NUNCA queda sin plan.
    """
    currentPlan(clientDate: String!): Plan!

    """Sesión in_progress del usuario, si existe."""
    myActiveSession: WorkoutSession

    """Historial: últimas N sesiones (completed + abandoned)."""
    myHistory(limit: Int = 30): [WorkoutSession!]!

    """Sesiones en un rango de fechas locales (YYYY-MM-DD, inclusivo)."""
    mySessionsBetween(startDate: String!, endDate: String!): [WorkoutSession!]!

    """Sesión por ID (solo si pertenece al usuario; null si no)."""
    session(id: ID!): WorkoutSession

    """Stats agregadas a partir de la fecha local del cliente."""
    mySessionStats(clientDate: String!): SessionStats!

    """
    Técnica del ejercicio: pasos, cuidados y búsqueda de video de YouTube.
    Cacheada en exercise_techniques por nombre normalizado del ejercicio.
    """
    exerciseTechnique(workoutId: String!, exerciseIndex: Int!): ExerciseTechnique!

    """
    Receta detallada (ingredientes + pasos + macros + tip) generada por
    Gemini a partir del nombre de una sugerencia de PlanMeal.
    Personalizada con el perfil del usuario. Cacheada en meal_recipes
    por (user_id, suggestion normalizada).

    DEPRECATED: usar mealRecipeById en flujos nuevos. Queda para retro-
    compatibilidad si alguna sugerencia ya está cacheada con el flujo viejo.
    """
    mealRecipe(suggestion: String!): MealRecipe!

    """
    Lista de recetas del catálogo apropiadas para una comida específica del
    plan (Desayuno, Almuerzo, Merienda, Cena, Snack). Filtra por:
      - dish_type derivado del mealName
      - calories_per_serving en rango [targetCalories * 0.7, * 1.4]
      - allergens compatibles con profile.allergies
    Ordenada por proximidad al target de calorías.
    """
    recipesForMeal(
      mealName: String!
      targetCalories: Int!
      limit: Int = 4
    ): [RecipeSummary!]!

    """
    Detalle completo de una receta del catálogo por id estable.
    Lookup directo en recipes_catalog (instantáneo) + Qwen genera el
    coach_tip personalizado (cacheado en meal_recipes por user+id).
    """
    mealRecipeById(id: ID!): MealRecipe!

    """Recetas favoritas del usuario, ordenadas por más recientes primero."""
    mySavedRecipes: [RecipeSummary!]!

    """
    Tip diario del coach, generado con LLM en base al perfil y al workout
    que toca hoy. Cacheado por (user, clientDate) — un mismo día siempre
    devuelve el mismo tip aunque se reinicie la app.
    """
    dailyCoachTip(clientDate: String!): String!

    """
    Fechas (YYYY-MM-DD) en las que el usuario confirmó su día de descanso.
    El cliente las usa para saber si ya tocó "Confirmar descanso" en una
    fecha y mostrar el estado correspondiente.
    """
    myRestConfirmations: [String!]!

    """
    Estado del día (consumido + target + restante) calculado a partir de
    los meal_logs del usuario para esa fecha local. Si el usuario aún no
    registró nada, devuelve 0 en todos los "consumed".
    """
    todayNutrition(clientDate: String!): DayNutrition!

    """
    Recetas del catálogo que ayudan a cerrar el día: filtra por las macros
    que faltan según los meal_logs de hoy. Si el usuario ya cubrió todo,
    devuelve recetas ligeras. Si todavía falta mucho, devuelve recetas
    proporcionalmente más grandes. Ordena por proximidad al "ideal per slot".
    """
    recipesForRemaining(
      clientDate: String!
      limit: Int = 6
    ): [RecipeSummary!]!

    """
    Historial de mensajes con la Coach IA, ordenado del más antiguo al más
    reciente. Cap por limit (default 100).
    """
    myCoachMessages(limit: Int = 100): [CoachMessage!]!
  }

  type Mutation {
    """Patch onboarding answers."""
    updateOnboarding(input: OnboardingInput!): Profile!

    """Mark onboarding as completed."""
    completeOnboarding: Profile!

    """
    Generate a new plan with Gemini using the user profile. Inserts a new
    row in plans (history is preserved). Returns the new plan on success
    or throws on failure (the failed attempt is recorded with status=failed).

    Si se pasa targetWeekStart (YYYY-MM-DD del lunes de la semana objetivo),
    el plan se asocia a esa semana. Si no, queda como plan "onboarding" sin
    week_start_date (compat con flujo viejo).
    """
    generatePlan(targetWeekStart: String, source: String): Plan!

    """Inicia una sesión de entrenamiento. Falla si ya hay una in_progress."""
    startSession(input: StartSessionInput!): WorkoutSession!

    """Registra (o actualiza, idempotente) una serie completada."""
    logSet(input: LogSetInput!): ExerciseLog!

    """Marca la sesión como completed y calcula duration_seconds."""
    completeSession(sessionId: ID!): WorkoutSession!

    """Marca la sesión como abandoned (el usuario cerró sin terminar)."""
    abandonSession(sessionId: ID!): WorkoutSession!

    """Marca una receta del catálogo como favorita. Idempotente (re-marcar no falla)."""
    saveRecipe(recipeId: ID!): Boolean!

    """Quita una receta de favoritos. Idempotente (quitar lo no guardado no falla)."""
    unsaveRecipe(recipeId: ID!): Boolean!

    """Confirma el descanso del día (YYYY-MM-DD). Idempotente."""
    confirmRestDay(clientDate: String!): Boolean!

    """Quita la confirmación de descanso del día. Idempotente."""
    unconfirmRestDay(clientDate: String!): Boolean!

    """
    Registra una comida consumida. Toma el snapshot de macros del catálogo
    al momento del log (si la receta cambia después, el log queda fijo).
    Devuelve el log creado.
    """
    logMeal(
      clientDate: String!
      recipeId: ID!
      mealName: String
    ): MealLog!

    """Borra un meal_log por id. Solo el dueño puede borrarlo."""
    removeMealLog(id: ID!): Boolean!

    """
    Analiza una foto de comida con visión (Gemini) y devuelve una estimación
    de plato + porción + macros + componentes. NO persiste la imagen ni el
    resultado: el cliente revisa/corrige y luego registra con logCustomMeal.

    La imagen viaja como base64 (sin prefijo data:). mimeType default
    'image/jpeg'. El backend rechaza imágenes vacías o demasiado grandes.
    """
    analyzeMealPhoto(
      imageBase64: String!
      mimeType: String
    ): MealAnalysis!

    """
    Registra una comida ad-hoc (sin receta del catálogo): foto analizada,
    edición manual o carga libre. Inserta en meal_logs con recipe_id NULL y
    los macros que le pasa el cliente (ya revisados por el usuario).
    Devuelve el log creado.
    """
    logCustomMeal(
      clientDate: String!
      name: String!
      mealName: String
      calories: Int!
      proteinG: Int!
      carbsG: Int!
      fatsG: Int!
    ): MealLog!

    """
    Envía un mensaje a la Coach IA. El backend persiste el mensaje del usuario,
    construye un prompt con perfil + plan + workout de hoy + historial reciente,
    llama a Qwen y persiste la respuesta del assistant. Si la IA propone un
    cambio al entreno, viene en action. Devuelve el mensaje del assistant.
    """
    sendCoachMessage(clientDate: String!, content: String!): CoachMessage!

    """
    Aplica la acción del mensaje al entreno de hoy (upsert en
    workout_adjustments por (user_id, local_date)). Idempotente — re-aplicar
    el mismo mensaje sobrescribe la fila. Devuelve true al guardar.
    """
    applyCoachAction(messageId: ID!, clientDate: String!): Boolean!

    """Borra todo el historial de chat del usuario."""
    clearCoachChat: Boolean!

    """
    Admin only: traduce nombres del catálogo de ejercicios a español usando
    Gemini en batches. Requiere JWT con role=service_role.
    """
    _adminTranslateExerciseCatalog(batchSize: Int = 100): TranslationResult!
  }

  type TranslationResult {
    pendingBefore: Int!
    translated: Int!
    pendingAfter: Int!
  }
`;
