/// Modelos de sesiones de entrenamiento y stats — espejo del schema GraphQL.

class WorkoutSession {
  final String id;
  final String? planId;
  final String workoutId;
  final String workoutName;
  final String? workoutFocus;
  final String localDate; // YYYY-MM-DD
  final DateTime startedAt;
  final DateTime? completedAt;
  final int? durationSeconds;
  final String status; // in_progress | completed | abandoned
  final List<ExerciseLog> logs;
  final int totalSets;
  final double totalVolumeKg;

  const WorkoutSession({
    required this.id,
    this.planId,
    required this.workoutId,
    required this.workoutName,
    this.workoutFocus,
    required this.localDate,
    required this.startedAt,
    this.completedAt,
    this.durationSeconds,
    required this.status,
    required this.logs,
    required this.totalSets,
    required this.totalVolumeKg,
  });

  bool get isCompleted => status == 'completed';
  bool get isActive => status == 'in_progress';

  factory WorkoutSession.fromMap(Map<String, dynamic> m) => WorkoutSession(
        id: m['id'] as String,
        planId: m['planId'] as String?,
        workoutId: m['workoutId'] as String,
        workoutName: m['workoutName'] as String,
        workoutFocus: m['workoutFocus'] as String?,
        localDate: m['localDate'] as String,
        startedAt: DateTime.parse(m['startedAt'] as String),
        completedAt: m['completedAt'] == null
            ? null
            : DateTime.parse(m['completedAt'] as String),
        durationSeconds: m['durationSeconds'] == null
            ? null
            : (m['durationSeconds'] as num).toInt(),
        status: m['status'] as String,
        logs: ((m['logs'] as List?) ?? const [])
            .map((l) => ExerciseLog.fromMap(l as Map<String, dynamic>))
            .toList(),
        totalSets: ((m['totalSets'] as num?) ?? 0).toInt(),
        totalVolumeKg: ((m['totalVolumeKg'] as num?) ?? 0).toDouble(),
      );
}

class ExerciseLog {
  final String id;
  final int exerciseIndex;
  final String exerciseName;
  final String? muscleGroup;
  final int setNumber;
  final int reps;
  final double weightKg;
  final DateTime loggedAt;

  const ExerciseLog({
    required this.id,
    required this.exerciseIndex,
    required this.exerciseName,
    this.muscleGroup,
    required this.setNumber,
    required this.reps,
    required this.weightKg,
    required this.loggedAt,
  });

  factory ExerciseLog.fromMap(Map<String, dynamic> m) => ExerciseLog(
        id: m['id'] as String,
        exerciseIndex: (m['exerciseIndex'] as num).toInt(),
        exerciseName: m['exerciseName'] as String,
        muscleGroup: m['muscleGroup'] as String?,
        setNumber: (m['setNumber'] as num).toInt(),
        reps: (m['reps'] as num).toInt(),
        weightKg: (m['weightKg'] as num).toDouble(),
        loggedAt: DateTime.parse(m['loggedAt'] as String),
      );
}

class SessionStats {
  final int streak;
  final int weekCompletedCount;
  final int weekTotalPlanned;
  final int totalSessions;
  final int totalDurationMinutes;
  final double thisWeekVolumeKg;

  const SessionStats({
    required this.streak,
    required this.weekCompletedCount,
    required this.weekTotalPlanned,
    required this.totalSessions,
    required this.totalDurationMinutes,
    required this.thisWeekVolumeKg,
  });

  factory SessionStats.fromMap(Map<String, dynamic> m) => SessionStats(
        streak: (m['streak'] as num).toInt(),
        weekCompletedCount: (m['weekCompletedCount'] as num).toInt(),
        weekTotalPlanned: (m['weekTotalPlanned'] as num).toInt(),
        totalSessions: (m['totalSessions'] as num).toInt(),
        totalDurationMinutes: (m['totalDurationMinutes'] as num).toInt(),
        thisWeekVolumeKg: (m['thisWeekVolumeKg'] as num).toDouble(),
      );

  static const empty = SessionStats(
    streak: 0,
    weekCompletedCount: 0,
    weekTotalPlanned: 0,
    totalSessions: 0,
    totalDurationMinutes: 0,
    thisWeekVolumeKg: 0,
  );
}
