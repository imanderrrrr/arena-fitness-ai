/// Modelos del plan generado por la IA — espejo del schema GraphQL.

class Plan {
  final String id;
  final DateTime generatedAt;
  final String status; // 'ready' | 'failed'
  final String? errorMessage;
  final PlanData? data;

  const Plan({
    required this.id,
    required this.generatedAt,
    required this.status,
    this.errorMessage,
    this.data,
  });

  factory Plan.fromMap(Map<String, dynamic> m) => Plan(
        id: m['id'] as String,
        generatedAt: DateTime.parse(m['generatedAt'] as String),
        status: m['status'] as String,
        errorMessage: m['errorMessage'] as String?,
        data: m['data'] == null
            ? null
            : PlanData.fromMap(m['data'] as Map<String, dynamic>),
      );
}

class PlanData {
  final PlanSummary summary;
  final List<PlanDay> weeklySchedule;
  final List<PlanWorkout> workouts;
  final PlanNutrition nutrition;
  final PlanCoach coach;

  /// Campos derivados del backend (presentes solo si la query los pidió con clientDate).
  final TodaySnapshot? today;
  final List<UpcomingSnapshot>? upcoming;
  final List<WeekDayStatus>? weekStatus;

  const PlanData({
    required this.summary,
    required this.weeklySchedule,
    required this.workouts,
    required this.nutrition,
    required this.coach,
    this.today,
    this.upcoming,
    this.weekStatus,
  });

  factory PlanData.fromMap(Map<String, dynamic> m) => PlanData(
        summary: PlanSummary.fromMap(m['summary'] as Map<String, dynamic>),
        weeklySchedule: (m['weeklySchedule'] as List)
            .map((d) => PlanDay.fromMap(d as Map<String, dynamic>))
            .toList(),
        workouts: (m['workouts'] as List)
            .map((w) => PlanWorkout.fromMap(w as Map<String, dynamic>))
            .toList(),
        nutrition: PlanNutrition.fromMap(m['nutrition'] as Map<String, dynamic>),
        coach: PlanCoach.fromMap(m['coach'] as Map<String, dynamic>),
        today: m['today'] == null
            ? null
            : TodaySnapshot.fromMap(m['today'] as Map<String, dynamic>),
        upcoming: m['upcoming'] == null
            ? null
            : (m['upcoming'] as List)
                .map((u) => UpcomingSnapshot.fromMap(u as Map<String, dynamic>))
                .toList(),
        weekStatus: m['weekStatus'] == null
            ? null
            : (m['weekStatus'] as List)
                .map((w) => WeekDayStatus.fromMap(w as Map<String, dynamic>))
                .toList(),
      );

  /// Busca un workout por id en la lista de workouts del plan.
  PlanWorkout? workoutById(String id) {
    try {
      return workouts.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }
}

class PlanSummary {
  final String headline;
  final String motivation;
  final int dailyCalories;
  final int weeklyWorkouts;

  const PlanSummary({
    required this.headline,
    required this.motivation,
    required this.dailyCalories,
    required this.weeklyWorkouts,
  });

  factory PlanSummary.fromMap(Map<String, dynamic> m) => PlanSummary(
        headline: m['headline'] as String,
        motivation: m['motivation'] as String,
        dailyCalories: (m['dailyCalories'] as num).toInt(),
        weeklyWorkouts: (m['weeklyWorkouts'] as num).toInt(),
      );
}

class PlanDay {
  final String day;
  final String? workoutId;
  final bool restDay;
  final String? notes;

  const PlanDay({
    required this.day,
    this.workoutId,
    required this.restDay,
    this.notes,
  });

  factory PlanDay.fromMap(Map<String, dynamic> m) => PlanDay(
        day: m['day'] as String,
        workoutId: m['workoutId'] as String?,
        restDay: m['restDay'] as bool,
        notes: m['notes'] as String?,
      );
}

class PlanWorkout {
  final String id;
  final String name;
  final String focus;
  final int durationMin;
  final List<PlanExercise> exercises;

  const PlanWorkout({
    required this.id,
    required this.name,
    required this.focus,
    required this.durationMin,
    required this.exercises,
  });

  factory PlanWorkout.fromMap(Map<String, dynamic> m) => PlanWorkout(
        id: m['id'] as String,
        name: m['name'] as String,
        focus: m['focus'] as String,
        durationMin: (m['durationMin'] as num).toInt(),
        // exercises puede no venir cuando el query pide el workout en forma
        // compacta (ej: weekStatus solo trae id/name/focus/durationMin).
        exercises: ((m['exercises'] as List?) ?? const [])
            .map((e) => PlanExercise.fromMap(e as Map<String, dynamic>))
            .toList(),
      );
}

class PlanExercise {
  final String name;
  final String muscleGroup;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? techniqueNotes;
  final List<String> alternatives;
  /// Peso sugerido por la IA. 0 si es bodyweight. Null si el plan es viejo.
  final double? suggestedWeightKg;

  const PlanExercise({
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.techniqueNotes,
    required this.alternatives,
    this.suggestedWeightKg,
  });

  factory PlanExercise.fromMap(Map<String, dynamic> m) => PlanExercise(
        name: m['name'] as String,
        muscleGroup: m['muscleGroup'] as String,
        sets: (m['sets'] as num).toInt(),
        reps: m['reps'] as String,
        restSeconds: (m['restSeconds'] as num).toInt(),
        techniqueNotes: m['techniqueNotes'] as String?,
        alternatives:
            (m['alternatives'] as List).map((e) => e.toString()).toList(),
        suggestedWeightKg: m['suggestedWeightKg'] == null
            ? null
            : (m['suggestedWeightKg'] as num).toDouble(),
      );
}

class PlanNutrition {
  final int dailyCalories;
  final int proteinG;
  final int carbsG;
  final int fatsG;
  final List<PlanMeal> meals;

  const PlanNutrition({
    required this.dailyCalories,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.meals,
  });

  factory PlanNutrition.fromMap(Map<String, dynamic> m) => PlanNutrition(
        dailyCalories: (m['dailyCalories'] as num).toInt(),
        proteinG: (m['proteinG'] as num).toInt(),
        carbsG: (m['carbsG'] as num).toInt(),
        fatsG: (m['fatsG'] as num).toInt(),
        meals: (m['meals'] as List)
            .map((e) => PlanMeal.fromMap(e as Map<String, dynamic>))
            .toList(),
      );
}

class PlanMeal {
  final String name;
  final int calories;
  final List<String> suggestions;

  const PlanMeal({
    required this.name,
    required this.calories,
    required this.suggestions,
  });

  factory PlanMeal.fromMap(Map<String, dynamic> m) => PlanMeal(
        name: m['name'] as String,
        calories: (m['calories'] as num).toInt(),
        suggestions:
            (m['suggestions'] as List).map((e) => e.toString()).toList(),
      );
}

class PlanCoach {
  final String tone;
  final String openingMessage;

  const PlanCoach({required this.tone, required this.openingMessage});

  factory PlanCoach.fromMap(Map<String, dynamic> m) => PlanCoach(
        tone: m['tone'] as String,
        openingMessage: m['openingMessage'] as String,
      );

  /// Tip corto rotativo: parte el `openingMessage` en oraciones y devuelve
  /// una según el día del año, así el coach "habla menos pero distinto cada
  /// cierto rato" sin llamadas extra al LLM.
  ///
  /// Si el mensaje tiene una sola oración larga, devuelve eso. Si no hay
  /// mensaje, devuelve string vacío.
  String currentTip([DateTime? now]) {
    final sentences = _splitSentences(openingMessage);
    if (sentences.isEmpty) return openingMessage.trim();
    final reference = now ?? DateTime.now();
    final dayOfYear = int.parse(
      // YYYY-DDD: día del año determinístico, mismo valor todo el día.
      '${reference.year}${reference.day.toString().padLeft(3, '0')}',
    );
    return sentences[dayOfYear % sentences.length];
  }

  /// Divide un texto en oraciones por puntos / signos finales. Conserva el
  /// signo. Descarta strings vacíos o muy cortos (probablemente artefactos).
  static List<String> _splitSentences(String text) {
    final regex = RegExp(r'[^.!?]+[.!?]+');
    final matches = regex.allMatches(text);
    final result = matches
        .map((m) => m.group(0)!.trim())
        .where((s) => s.length >= 8)
        .toList();
    if (result.isEmpty && text.trim().isNotEmpty) {
      // Sin signos finales: devolvemos el texto tal cual como única oración.
      return [text.trim()];
    }
    return result;
  }
}

/// Snapshot del día actual — decidido por el backend a partir del clientDate.
class TodaySnapshot {
  final String day;
  final String dayShort;
  final int dayIndex;
  final bool isRestDay;
  final PlanWorkout? workout;
  final String? notes;
  final String? activeSessionId;
  final String? completedSessionId;

  const TodaySnapshot({
    required this.day,
    required this.dayShort,
    required this.dayIndex,
    required this.isRestDay,
    this.workout,
    this.notes,
    this.activeSessionId,
    this.completedSessionId,
  });

  bool get hasActiveSession => activeSessionId != null;
  bool get hasCompletedToday => completedSessionId != null;

  factory TodaySnapshot.fromMap(Map<String, dynamic> m) => TodaySnapshot(
        day: m['day'] as String,
        dayShort: m['dayShort'] as String,
        dayIndex: (m['dayIndex'] as num).toInt(),
        isRestDay: m['isRestDay'] as bool,
        workout: m['workout'] == null
            ? null
            : PlanWorkout.fromMap(m['workout'] as Map<String, dynamic>),
        notes: m['notes'] as String?,
        activeSessionId: m['activeSessionId'] as String?,
        completedSessionId: m['completedSessionId'] as String?,
      );
}

class UpcomingSnapshot {
  final String day;
  final int daysFromNow;
  final PlanWorkout workout;
  final String? notes;

  const UpcomingSnapshot({
    required this.day,
    required this.daysFromNow,
    required this.workout,
    this.notes,
  });

  factory UpcomingSnapshot.fromMap(Map<String, dynamic> m) => UpcomingSnapshot(
        day: m['day'] as String,
        daysFromNow: (m['daysFromNow'] as num).toInt(),
        workout: PlanWorkout.fromMap(m['workout'] as Map<String, dynamic>),
        notes: m['notes'] as String?,
      );
}

class WeekDayStatus {
  final String day;
  final String dayShort;
  final int dayIndex;
  final bool isRestDay;
  final bool isToday;
  final bool isPast;
  final PlanWorkout? workout;
  final bool isCompleted;
  final String? sessionId;

  const WeekDayStatus({
    required this.day,
    required this.dayShort,
    required this.dayIndex,
    required this.isRestDay,
    required this.isToday,
    required this.isPast,
    this.workout,
    this.isCompleted = false,
    this.sessionId,
  });

  factory WeekDayStatus.fromMap(Map<String, dynamic> m) => WeekDayStatus(
        day: m['day'] as String,
        dayShort: m['dayShort'] as String,
        dayIndex: (m['dayIndex'] as num).toInt(),
        isRestDay: m['isRestDay'] as bool,
        isToday: m['isToday'] as bool,
        isPast: m['isPast'] as bool,
        workout: m['workout'] == null
            ? null
            : PlanWorkout.fromMap(m['workout'] as Map<String, dynamic>),
        isCompleted: (m['isCompleted'] as bool?) ?? false,
        sessionId: m['sessionId'] as String?,
      );
}
