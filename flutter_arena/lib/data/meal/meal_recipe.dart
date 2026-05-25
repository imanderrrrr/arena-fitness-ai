// Receta detallada — ingredientes, pasos, macros, coach tip.
// Generada por el backend con Gemini y cacheada por (user_id, suggestion).

class MealIngredient {
  final String name;
  final String quantity;

  const MealIngredient({required this.name, required this.quantity});

  factory MealIngredient.fromMap(Map<String, dynamic> m) => MealIngredient(
        name: (m['name'] as String?) ?? '',
        quantity: (m['quantity'] as String?) ?? '',
      );
}

class MealRecipe {
  /// id estable del catálogo (ej "spoonacular:756814"). null para recetas
  /// legacy generadas por LLM antes del refactor catalog-first.
  final String? id;
  final String title;
  final int prepMinutes;
  final int servings;
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatsG;
  final List<MealIngredient> ingredients;
  final List<String> steps;
  final String coachTip;
  final String source;
  final String? imageUrl;
  final bool isSaved;

  const MealRecipe({
    this.id,
    required this.title,
    required this.prepMinutes,
    required this.servings,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.ingredients,
    required this.steps,
    required this.coachTip,
    this.source = 'gemini',
    this.imageUrl,
    this.isSaved = false,
  });

  factory MealRecipe.fromMap(Map<String, dynamic> m) => MealRecipe(
        id: m['id'] as String?,
        title: (m['title'] as String?) ?? '',
        prepMinutes: (m['prepMinutes'] as num?)?.toInt() ?? 0,
        servings: (m['servings'] as num?)?.toInt() ?? 1,
        calories: (m['calories'] as num?)?.toInt() ?? 0,
        proteinG: (m['proteinG'] as num?)?.toInt() ?? 0,
        carbsG: (m['carbsG'] as num?)?.toInt() ?? 0,
        fatsG: (m['fatsG'] as num?)?.toInt() ?? 0,
        ingredients: ((m['ingredients'] as List?) ?? const [])
            .map((e) => MealIngredient.fromMap(e as Map<String, dynamic>))
            .toList(),
        steps: ((m['steps'] as List?) ?? const [])
            .map((s) => s.toString())
            .toList(),
        coachTip: (m['coachTip'] as String?) ?? '',
        source: (m['source'] as String?) ?? 'gemini',
        imageUrl: m['imageUrl'] as String?,
        isSaved: (m['isSaved'] as bool?) ?? false,
      );
}
