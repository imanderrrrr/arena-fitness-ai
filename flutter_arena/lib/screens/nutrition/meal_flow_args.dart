import 'dart:typed_data';
import '../../data/meal/meal_analysis.dart';

/// Tipos de comida del día. El usuario elige para cuál registra (opcional).
const List<String> kMealTypes = [
  'Desayuno',
  'Almuerzo',
  'Merienda',
  'Cena',
  'Snack',
];

/// Argumentos que viajan entre las pantallas del flujo de registro por foto.
/// Se pasan vía `context.push(..., extra: ...)` de go_router — son efímeros y
/// específicos de la UI (incluyen los bytes de la foto solo para preview; la
/// imagen no se persiste en ningún lado).

/// Revisión post-análisis: la estimación + la foto para mostrar.
class RevisionComidaArgs {
  final MealAnalysis analysis;

  /// Bytes de la foto, solo para el preview en pantalla. No se sube.
  final Uint8List? imageBytes;

  /// Tipo de comida preseleccionado en "Registrar" (Desayuno/Almuerzo/...).
  final String? mealName;

  const RevisionComidaArgs({
    required this.analysis,
    this.imageBytes,
    this.mealName,
  });
}

/// Edición manual: arranca desde una estimación (si vino de una foto) o en
/// blanco (entrada directa). `mealName` es el tipo de comida ya elegido.
class EditarComidaArgs {
  final MealAnalysis? analysis;
  final String? mealName;

  const EditarComidaArgs({this.analysis, this.mealName});
}
