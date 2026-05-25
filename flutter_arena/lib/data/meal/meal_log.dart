/// Una comida registrada por el usuario (un tap en "Registrar esta comida").
/// Snapshot: los macros quedan fijos aunque la receta en el catálogo cambie.
class MealLog {
  final String id;

  /// ID estable del catálogo (ej: "spoonacular:756814"). null si la receta
  /// fue removida del catálogo después de loguearla.
  final String? recipeId;
  final String recipeName;

  /// Comida del plan a la que se asoció (Desayuno/Almuerzo/...). Puede ser null.
  final String? mealName;

  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatsG;

  /// ISO timestamp del momento del log.
  final String loggedAt;

  const MealLog({
    required this.id,
    required this.recipeId,
    required this.recipeName,
    required this.mealName,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.loggedAt,
  });

  factory MealLog.fromMap(Map<String, dynamic> m) => MealLog(
        id: m['id'] as String,
        recipeId: m['recipeId'] as String?,
        recipeName: m['recipeName'] as String,
        mealName: m['mealName'] as String?,
        calories: (m['calories'] as num).toInt(),
        proteinG: (m['proteinG'] as num).toInt(),
        carbsG: (m['carbsG'] as num).toInt(),
        fatsG: (m['fatsG'] as num).toInt(),
        loggedAt: m['loggedAt'] as String,
      );
}
