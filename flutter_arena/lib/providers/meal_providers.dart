import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/meal/meal_recipe.dart';
import '../data/meal/meal_recipe_repository.dart';
import '../data/meal/recipe_summary.dart';
import 'auth_providers.dart';

final mealRecipeRepositoryProvider = Provider<MealRecipeRepository>((ref) {
  // HTTP directo; no necesita el GraphQLClient.
  return MealRecipeRepository();
});

/// Args del provider `recipesForMealProvider`: nombre de la comida (Desayuno,
/// Almuerzo, etc.) + target de calorías para filtrar.
class RecipesForMealArgs {
  final String mealName;
  final int targetCalories;
  final int limit;
  const RecipesForMealArgs({
    required this.mealName,
    required this.targetCalories,
    this.limit = 4,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecipesForMealArgs &&
          mealName == other.mealName &&
          targetCalories == other.targetCalories &&
          limit == other.limit;

  @override
  int get hashCode => Object.hash(mealName, targetCalories, limit);
}

/// Lista de recetas del catálogo filtradas por comida + kcal + alergias.
/// El backend hace todo el filtrado; el cliente solo transporta.
final recipesForMealProvider =
    FutureProvider.family<List<RecipeSummary>, RecipesForMealArgs>((ref, args) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  return ref.read(mealRecipeRepositoryProvider).fetchForMeal(
        mealName: args.mealName,
        targetCalories: args.targetCalories,
        limit: args.limit,
      );
});

/// Receta completa por id estable del catálogo (instantáneo + coach_tip).
/// Cacheado server-side por user+id.
final mealRecipeByIdProvider =
    FutureProvider.family<MealRecipe, String>((ref, id) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  return ref.read(mealRecipeRepositoryProvider).fetchById(id: id);
});

/// DEPRECATED: receta por nombre de sugerencia (flujo viejo, antes del
/// catálogo). Quedó por compatibilidad si algo todavía la usa.
final mealRecipeProvider =
    FutureProvider.family<MealRecipe, String>((ref, suggestion) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  return ref.read(mealRecipeRepositoryProvider).fetch(suggestion: suggestion);
});

/// Lista de recetas favoritas del usuario.
final mySavedRecipesProvider =
    FutureProvider<List<RecipeSummary>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.read(mealRecipeRepositoryProvider).fetchSaved();
});

/// Notifier para guardar/quitar favoritos. Después de cada operación
/// invalida `mySavedRecipesProvider` y el detalle correspondiente
/// (para refrescar `isSaved`).
class SaveRecipeNotifier extends FamilyAsyncNotifier<void, String> {
  @override
  Future<void> build(String recipeId) async {
    // El estado del notifier es "loading/data/error" de la última operación,
    // no el flag isSaved (eso vive en el detalle / lista).
  }

  Future<void> save() async {
    final recipeId = arg;
    state = const AsyncLoading();
    try {
      await ref.read(mealRecipeRepositoryProvider).save(recipeId: recipeId);
      ref.invalidate(mySavedRecipesProvider);
      ref.invalidate(mealRecipeByIdProvider(recipeId));
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> unsave() async {
    final recipeId = arg;
    state = const AsyncLoading();
    try {
      await ref.read(mealRecipeRepositoryProvider).unsave(recipeId: recipeId);
      ref.invalidate(mySavedRecipesProvider);
      ref.invalidate(mealRecipeByIdProvider(recipeId));
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final saveRecipeNotifierProvider =
    AsyncNotifierProvider.family<SaveRecipeNotifier, void, String>(
  SaveRecipeNotifier.new,
);
