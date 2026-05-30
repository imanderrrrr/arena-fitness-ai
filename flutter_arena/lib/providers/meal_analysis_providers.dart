import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/meal/meal_analysis_repository.dart';

/// Repositorio del análisis de comida por foto. HTTP directo; no necesita el
/// GraphQLClient (mismo criterio que los otros repos de meal).
final mealAnalysisRepositoryProvider =
    Provider<MealAnalysisRepository>((ref) => MealAnalysisRepository());
