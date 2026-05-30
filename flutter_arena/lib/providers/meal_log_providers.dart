import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/meal/day_nutrition.dart';
import '../data/meal/meal_log_repository.dart';
import '../data/meal/recipe_summary.dart';
import 'auth_providers.dart';
import 'plan_providers.dart' show formatClientDate;

final mealLogRepositoryProvider = Provider<MealLogRepository>((ref) {
  return MealLogRepository();
});

/// Estado nutricional del día (clientDate de hoy local).
final todayNutritionProvider = FutureProvider<DayNutrition>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  final clientDate = formatClientDate(DateTime.now());
  return ref.read(mealLogRepositoryProvider).fetchToday(clientDate);
});

/// Recetas recomendadas para cerrar el día según lo que falta.
final recipesForRemainingProvider =
    FutureProvider<List<RecipeSummary>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  final clientDate = formatClientDate(DateTime.now());
  return ref
      .read(mealLogRepositoryProvider)
      .fetchForRemaining(clientDate: clientDate, limit: 6);
});

/// Args del notifier: la fecha local y el id de la receta a loguear.
class LogMealArgs {
  final String clientDate;
  final String recipeId;
  final String? mealName;
  const LogMealArgs({
    required this.clientDate,
    required this.recipeId,
    this.mealName,
  });
}

/// Notifier para `logMeal` y `removeMealLog`. Después de cada operación
/// invalida `todayNutritionProvider` y `recipesForRemainingProvider` para
/// que la UI refleje el nuevo estado.
class LogMealNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> logMeal({
    required String clientDate,
    required String recipeId,
    String? mealName,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(mealLogRepositoryProvider).logMeal(
            clientDate: clientDate,
            recipeId: recipeId,
            mealName: mealName,
          );
      ref.invalidate(todayNutritionProvider);
      ref.invalidate(recipesForRemainingProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  /// Registra una comida ad-hoc (foto analizada / edición manual / carga
  /// libre). Mismo refresh de estado que [logMeal].
  Future<void> logCustomMeal({
    required String clientDate,
    required String name,
    String? mealName,
    required int calories,
    required int proteinG,
    required int carbsG,
    required int fatsG,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(mealLogRepositoryProvider).logCustomMeal(
            clientDate: clientDate,
            name: name,
            mealName: mealName,
            calories: calories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatsG: fatsG,
          );
      ref.invalidate(todayNutritionProvider);
      ref.invalidate(recipesForRemainingProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> removeMealLog(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(mealLogRepositoryProvider).removeMealLog(id);
      ref.invalidate(todayNutritionProvider);
      ref.invalidate(recipesForRemainingProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final logMealNotifierProvider =
    AsyncNotifierProvider<LogMealNotifier, void>(LogMealNotifier.new);
