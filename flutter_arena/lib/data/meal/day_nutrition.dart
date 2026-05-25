import 'meal_log.dart';

/// Estado nutricional del día: targets del plan + consumido (suma de logs)
/// + restante (target - consumido, mínimo 0).
class DayNutrition {
  final String date;

  final int caloriesConsumed;
  final int caloriesTarget;
  final int caloriesRemaining;

  final int proteinConsumed;
  final int proteinTarget;
  final int proteinRemaining;

  final int carbsConsumed;
  final int carbsTarget;
  final int carbsRemaining;

  final int fatsConsumed;
  final int fatsTarget;
  final int fatsRemaining;

  final List<MealLog> logs;

  const DayNutrition({
    required this.date,
    required this.caloriesConsumed,
    required this.caloriesTarget,
    required this.caloriesRemaining,
    required this.proteinConsumed,
    required this.proteinTarget,
    required this.proteinRemaining,
    required this.carbsConsumed,
    required this.carbsTarget,
    required this.carbsRemaining,
    required this.fatsConsumed,
    required this.fatsTarget,
    required this.fatsRemaining,
    required this.logs,
  });

  factory DayNutrition.fromMap(Map<String, dynamic> m) => DayNutrition(
        date: m['date'] as String,
        caloriesConsumed: (m['caloriesConsumed'] as num).toInt(),
        caloriesTarget: (m['caloriesTarget'] as num).toInt(),
        caloriesRemaining: (m['caloriesRemaining'] as num).toInt(),
        proteinConsumed: (m['proteinConsumed'] as num).toInt(),
        proteinTarget: (m['proteinTarget'] as num).toInt(),
        proteinRemaining: (m['proteinRemaining'] as num).toInt(),
        carbsConsumed: (m['carbsConsumed'] as num).toInt(),
        carbsTarget: (m['carbsTarget'] as num).toInt(),
        carbsRemaining: (m['carbsRemaining'] as num).toInt(),
        fatsConsumed: (m['fatsConsumed'] as num).toInt(),
        fatsTarget: (m['fatsTarget'] as num).toInt(),
        fatsRemaining: (m['fatsRemaining'] as num).toInt(),
        logs: (m['logs'] as List)
            .map((e) => MealLog.fromMap(e as Map<String, dynamic>))
            .toList(),
      );

  /// Porcentaje 0..1 de calorías cumplidas (puede pasar 1 si se excedió).
  double get caloriesProgress =>
      caloriesTarget == 0 ? 0 : caloriesConsumed / caloriesTarget;

  double get proteinProgress =>
      proteinTarget == 0 ? 0 : proteinConsumed / proteinTarget;

  double get carbsProgress =>
      carbsTarget == 0 ? 0 : carbsConsumed / carbsTarget;

  double get fatsProgress =>
      fatsTarget == 0 ? 0 : fatsConsumed / fatsTarget;
}
