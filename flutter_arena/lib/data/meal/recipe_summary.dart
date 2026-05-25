// Versión liviana de una receta para listas (sin ingredientes ni pasos).
// La usa el tab Nutrición para mostrar los chips clickeables por comida.

class RecipeSummary {
  final String id;
  final String title;
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatsG;
  final int prepMinutes;
  final String? imageUrl;

  const RecipeSummary({
    required this.id,
    required this.title,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.prepMinutes,
    this.imageUrl,
  });

  factory RecipeSummary.fromMap(Map<String, dynamic> m) => RecipeSummary(
        id: m['id'] as String,
        title: m['title'] as String,
        calories: (m['calories'] as num).toInt(),
        proteinG: (m['proteinG'] as num).toInt(),
        carbsG: (m['carbsG'] as num).toInt(),
        fatsG: (m['fatsG'] as num).toInt(),
        prepMinutes: (m['prepMinutes'] as num).toInt(),
        imageUrl: m['imageUrl'] as String?,
      );
}
