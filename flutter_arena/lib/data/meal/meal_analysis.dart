// Resultado de analizar una foto de comida con visión (Gemini), devuelto por
// la mutation `analyzeMealPhoto`. Es una estimación EFÍMERA: no se persiste
// nada server-side. El usuario la revisa/corrige y recién ahí se registra con
// `logCustomMeal`. Los macros son TOTALES de la porción visible.

/// Confianza del modelo al estimar la comida. Mapea el enum GraphQL
/// `MealAnalysisConfidence` (ALTA/MEDIA/BAJA).
enum MealConfidence {
  alta,
  media,
  baja;

  static MealConfidence fromGraphql(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'ALTA':
        return MealConfidence.alta;
      case 'BAJA':
        return MealConfidence.baja;
      default:
        return MealConfidence.media;
    }
  }

  /// Etiqueta lista para mostrar en la UI ("Alta" / "Media" / "Baja").
  String get label => switch (this) {
        MealConfidence.alta => 'Alta',
        MealConfidence.media => 'Media',
        MealConfidence.baja => 'Baja',
      };
}

/// Un componente identificado dentro del plato (ej: "Pechuga de pollo").
class MealComponent {
  final String name;

  /// Cantidad estimada como texto libre (ej: "160 g", "1 taza").
  final String quantity;

  /// Calorías aproximadas que aporta este componente a la porción.
  final int calories;

  const MealComponent({
    required this.name,
    required this.quantity,
    required this.calories,
  });

  factory MealComponent.fromMap(Map<String, dynamic> m) => MealComponent(
        name: (m['name'] as String?) ?? '',
        quantity: (m['quantity'] as String?) ?? '',
        calories: (m['calories'] as num?)?.toInt() ?? 0,
      );
}

/// Estimación nutricional de una foto de comida.
class MealAnalysis {
  /// False si la foto no contiene comida (persona, objeto, paisaje, etc).
  final bool isFood;

  /// Nombre corto del plato en español (ej: "Milanesa con puré").
  final String dishName;

  /// Porción estimada como texto (ej: "1 plato · ~350 g").
  final String portionDescription;

  final MealConfidence confidence;

  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatsG;

  /// Desglose de los componentes principales del plato (máx. 6).
  final List<MealComponent> components;

  const MealAnalysis({
    required this.isFood,
    required this.dishName,
    required this.portionDescription,
    required this.confidence,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatsG,
    required this.components,
  });

  factory MealAnalysis.fromMap(Map<String, dynamic> m) => MealAnalysis(
        isFood: (m['isFood'] as bool?) ?? false,
        dishName: (m['dishName'] as String?) ?? '',
        portionDescription: (m['portionDescription'] as String?) ?? '',
        confidence: MealConfidence.fromGraphql(m['confidence'] as String?),
        calories: (m['calories'] as num?)?.toInt() ?? 0,
        proteinG: (m['proteinG'] as num?)?.toInt() ?? 0,
        carbsG: (m['carbsG'] as num?)?.toInt() ?? 0,
        fatsG: (m['fatsG'] as num?)?.toInt() ?? 0,
        components: ((m['components'] as List?) ?? const [])
            .map((e) => MealComponent.fromMap(e as Map<String, dynamic>))
            .toList(),
      );
}
