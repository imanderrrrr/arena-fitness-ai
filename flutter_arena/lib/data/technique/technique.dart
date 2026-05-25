/// Técnica de un ejercicio — pasos, cuidados y video de YouTube.
/// Generado por el backend con Gemini y cacheado en `exercise_techniques`.

class ExerciseTechnique {
  final String exerciseName;
  final String muscleGroup;
  final String? equipment;
  final String? level;
  final int sets;
  final String reps;
  final int restSeconds;
  final List<String> steps;
  final List<String> warnings;
  final List<String> musclesWorked;
  final String? videoUrl;
  final String videoSearchQuery;
  final List<String> imageUrls;
  final String source; // 'catalog' | 'gemini'
  final String coachTip;

  const ExerciseTechnique({
    required this.exerciseName,
    required this.muscleGroup,
    this.equipment,
    this.level,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.steps,
    required this.warnings,
    required this.musclesWorked,
    this.videoUrl,
    required this.videoSearchQuery,
    this.imageUrls = const [],
    this.source = 'gemini',
    this.coachTip = '',
  });

  bool get hasAnimation => imageUrls.length >= 2;

  factory ExerciseTechnique.fromMap(Map<String, dynamic> m) =>
      ExerciseTechnique(
        exerciseName: m['exerciseName'] as String,
        muscleGroup: m['muscleGroup'] as String,
        equipment: m['equipment'] as String?,
        level: m['level'] as String?,
        sets: (m['sets'] as num).toInt(),
        reps: m['reps'] as String,
        restSeconds: (m['restSeconds'] as num).toInt(),
        steps: ((m['steps'] as List?) ?? const [])
            .map((s) => s.toString())
            .toList(),
        warnings: ((m['warnings'] as List?) ?? const [])
            .map((s) => s.toString())
            .toList(),
        musclesWorked: ((m['musclesWorked'] as List?) ?? const [])
            .map((s) => s.toString())
            .toList(),
        videoUrl: m['videoUrl'] as String?,
        videoSearchQuery: m['videoSearchQuery'] as String,
        imageUrls: ((m['imageUrls'] as List?) ?? const [])
            .map((s) => s.toString())
            .toList(),
        source: (m['source'] as String?) ?? 'gemini',
        coachTip: (m['coachTip'] as String?) ?? '',
      );
}
