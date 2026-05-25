import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'meal_recipe.dart';
import 'recipe_summary.dart';

class MealRecipeRepositoryException implements Exception {
  final String message;
  final String? code;
  MealRecipeRepositoryException(this.message, {this.code});
  @override
  String toString() => 'MealRecipeRepositoryException($code): $message';
}

const String _kRecipeFields = r'''
  id
  title
  prepMinutes
  servings
  calories
  proteinG
  carbsG
  fatsG
  ingredients { name quantity }
  steps
  coachTip
  source
  imageUrl
  isSaved
''';

final String _kQueryMealRecipe = '''
  query MealRecipe(\$suggestion: String!) {
    mealRecipe(suggestion: \$suggestion) {
      $_kRecipeFields
    }
  }
''';

final String _kQueryMealRecipeById = '''
  query MealRecipeById(\$id: ID!) {
    mealRecipeById(id: \$id) {
      $_kRecipeFields
    }
  }
''';

const String _kSummaryFields = r'''
  id
  title
  calories
  proteinG
  carbsG
  fatsG
  prepMinutes
  imageUrl
''';

final String _kQueryRecipesForMeal = '''
  query RecipesForMeal(\$mealName: String!, \$targetCalories: Int!, \$limit: Int) {
    recipesForMeal(mealName: \$mealName, targetCalories: \$targetCalories, limit: \$limit) {
      $_kSummaryFields
    }
  }
''';

final String _kQueryMySavedRecipes = '''
  query MySavedRecipes {
    mySavedRecipes {
      $_kSummaryFields
    }
  }
''';

const String _kMutationSaveRecipe = r'''
  mutation SaveRecipe($recipeId: ID!) {
    saveRecipe(recipeId: $recipeId)
  }
''';

const String _kMutationUnsaveRecipe = r'''
  mutation UnsaveRecipe($recipeId: ID!) {
    unsaveRecipe(recipeId: $recipeId)
  }
''';

/// Repositorio de recetas detalladas. Mismo workaround del bug
/// `Stream.timeout` interno de graphql_flutter (5s default) que usa
/// PlanRepository y TechniqueRepository: HTTP directo con 60s timeout
/// porque Gemini puede tardar 10-20s en generar.
class MealRecipeRepository {
  MealRecipeRepository([Object? _]);

  /// DEPRECATED: usar [fetchById] o [fetchForMeal]. Quedó por compatibilidad
  /// con cache viejo basado en suggestion strings.
  Future<MealRecipe> fetch({required String suggestion}) async {
    final data = await _post(
      query: _kQueryMealRecipe,
      variables: {'suggestion': suggestion},
      operation: 'mealRecipe',
    );
    return MealRecipe.fromMap(data);
  }

  /// Receta completa por id estable del catálogo. Lookup directo en DB
  /// + coach_tip personalizado (cacheado server-side por user).
  Future<MealRecipe> fetchById({required String id}) async {
    final data = await _post(
      query: _kQueryMealRecipeById,
      variables: {'id': id},
      operation: 'mealRecipeById',
    );
    return MealRecipe.fromMap(data);
  }

  /// Lista de recetas del catálogo para una comida del plan, filtradas por
  /// dish_type + target de calorías + alergias del user.
  Future<List<RecipeSummary>> fetchForMeal({
    required String mealName,
    required int targetCalories,
    int limit = 4,
  }) async {
    return _fetchSummaries(
      query: _kQueryRecipesForMeal,
      variables: {
        'mealName': mealName,
        'targetCalories': targetCalories,
        'limit': limit,
      },
      operation: 'recipesForMeal',
    );
  }

  /// Lista de recetas favoritas del usuario.
  Future<List<RecipeSummary>> fetchSaved() async {
    return _fetchSummaries(
      query: _kQueryMySavedRecipes,
      variables: const {},
      operation: 'mySavedRecipes',
    );
  }

  /// Marca una receta como favorita. Idempotente (re-guardar no falla).
  Future<void> save({required String recipeId}) async {
    await _postBool(
      query: _kMutationSaveRecipe,
      variables: {'recipeId': recipeId},
      operation: 'saveRecipe',
    );
  }

  /// Quita una receta de favoritos. Idempotente.
  Future<void> unsave({required String recipeId}) async {
    await _postBool(
      query: _kMutationUnsaveRecipe,
      variables: {'recipeId': recipeId},
      operation: 'unsaveRecipe',
    );
  }

  Future<List<RecipeSummary>> _fetchSummaries({
    required String query,
    required Map<String, dynamic> variables,
    required String operation,
  }) async {
    final session = _requireSession();
    final url = Uri.parse(Env.graphqlUrl);
    final http.Response res;
    try {
      res = await http
          .post(
            url,
            headers: _headers(session.accessToken),
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw MealRecipeRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }
    final json = _decodeOrThrow(res);
    final list = (json['data'] as Map<String, dynamic>?)?[operation] as List?;
    if (list == null) return const [];
    return list
        .map((e) => RecipeSummary.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _postBool({
    required String query,
    required Map<String, dynamic> variables,
    required String operation,
  }) async {
    final session = _requireSession();
    final url = Uri.parse(Env.graphqlUrl);
    final http.Response res;
    try {
      res = await http
          .post(
            url,
            headers: _headers(session.accessToken),
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw MealRecipeRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }
    _decodeOrThrow(res); // tira si hay errores GraphQL
  }

  // ─── Helpers privados ──────────────────────────────────────────

  Future<Map<String, dynamic>> _post({
    required String query,
    required Map<String, dynamic> variables,
    required String operation,
  }) async {
    final session = _requireSession();
    final url = Uri.parse(Env.graphqlUrl);
    final http.Response res;
    try {
      res = await http
          .post(
            url,
            headers: _headers(session.accessToken),
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw MealRecipeRepositoryException('Error de red: $e', code: 'NETWORK');
    }
    final json = _decodeOrThrow(res);
    final data = json['data'] as Map<String, dynamic>?;
    final m = data?[operation] as Map<String, dynamic>?;
    if (m == null) {
      throw MealRecipeRepositoryException(
        'Respuesta vacía para $operation',
        code: 'NO_DATA',
      );
    }
    return m;
  }

  Session _requireSession() {
    final s = Supabase.instance.client.auth.currentSession;
    if (s == null) {
      throw MealRecipeRepositoryException(
        'Sin sesión activa',
        code: 'UNAUTHENTICATED',
      );
    }
    return s;
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'apikey': Env.supabaseAnonKey,
        'Content-Type': 'application/json',
      };

  Map<String, dynamic> _decodeOrThrow(http.Response res) {
    if (res.statusCode != 200) {
      throw MealRecipeRepositoryException(
        'HTTP ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}',
        code: 'HTTP_ERROR',
      );
    }
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      throw MealRecipeRepositoryException(
        'Respuesta no JSON: $e',
        code: 'PARSE',
      );
    }
    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw MealRecipeRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }
    return json;
  }
}
