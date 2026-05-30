import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'day_nutrition.dart';
import 'meal_log.dart';
import 'recipe_summary.dart';

class MealLogRepositoryException implements Exception {
  final String message;
  final String? code;
  MealLogRepositoryException(this.message, {this.code});
  @override
  String toString() => 'MealLogRepositoryException($code): $message';
}

const String _kMealLogFields = r'''
  id
  recipeId
  recipeName
  mealName
  calories
  proteinG
  carbsG
  fatsG
  loggedAt
''';

final String _kQueryTodayNutrition = '''
  query TodayNutrition(\$clientDate: String!) {
    todayNutrition(clientDate: \$clientDate) {
      date
      caloriesConsumed caloriesTarget caloriesRemaining
      proteinConsumed proteinTarget proteinRemaining
      carbsConsumed carbsTarget carbsRemaining
      fatsConsumed fatsTarget fatsRemaining
      logs { $_kMealLogFields }
    }
  }
''';

final String _kQueryRecipesForRemaining = r'''
  query RecipesForRemaining($clientDate: String!, $limit: Int) {
    recipesForRemaining(clientDate: $clientDate, limit: $limit) {
      id title calories proteinG carbsG fatsG prepMinutes imageUrl
    }
  }
''';

final String _kMutationLogMeal = '''
  mutation LogMeal(\$clientDate: String!, \$recipeId: ID!, \$mealName: String) {
    logMeal(clientDate: \$clientDate, recipeId: \$recipeId, mealName: \$mealName) {
      $_kMealLogFields
    }
  }
''';

final String _kMutationLogCustomMeal = '''
  mutation LogCustomMeal(
    \$clientDate: String!
    \$name: String!
    \$mealName: String
    \$calories: Int!
    \$proteinG: Int!
    \$carbsG: Int!
    \$fatsG: Int!
  ) {
    logCustomMeal(
      clientDate: \$clientDate
      name: \$name
      mealName: \$mealName
      calories: \$calories
      proteinG: \$proteinG
      carbsG: \$carbsG
      fatsG: \$fatsG
    ) {
      $_kMealLogFields
    }
  }
''';

const String _kMutationRemoveMealLog = r'''
  mutation RemoveMealLog($id: ID!) {
    removeMealLog(id: $id)
  }
''';

/// Repositorio para registrar comidas consumidas y leer el estado nutricional
/// del día. Cero lógica de negocio en el cliente: todo lo decide el backend
/// (suma de logs, restas vs target, recomendación de recetas para cerrar
/// el día).
class MealLogRepository {
  MealLogRepository();

  /// Estado nutricional del día (consumido/target/restante + logs).
  Future<DayNutrition> fetchToday(String clientDate) async {
    final data = await _post(
      query: _kQueryTodayNutrition,
      variables: {'clientDate': clientDate},
      operation: 'todayNutrition',
    );
    return DayNutrition.fromMap(data);
  }

  /// Recetas que cierran el día según lo que falta.
  Future<List<RecipeSummary>> fetchForRemaining({
    required String clientDate,
    int limit = 6,
  }) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({
        'query': _kQueryRecipesForRemaining,
        'variables': {'clientDate': clientDate, 'limit': limit},
      }),
    );
    final json = _decodeOrThrow(res);
    final list = (json['data'] as Map<String, dynamic>?)?['recipesForRemaining']
        as List?;
    if (list == null) return const [];
    return list
        .map((e) => RecipeSummary.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Registra una comida consumida y devuelve el log creado.
  Future<MealLog> logMeal({
    required String clientDate,
    required String recipeId,
    String? mealName,
  }) async {
    final data = await _post(
      query: _kMutationLogMeal,
      variables: {
        'clientDate': clientDate,
        'recipeId': recipeId,
        'mealName': mealName,
      },
      operation: 'logMeal',
    );
    return MealLog.fromMap(data);
  }

  /// Registra una comida ad-hoc (foto analizada, edición manual o carga
  /// libre): sin receta del catálogo. Los macros los provee el cliente, ya
  /// revisados por el usuario. Devuelve el log creado.
  Future<MealLog> logCustomMeal({
    required String clientDate,
    required String name,
    String? mealName,
    required int calories,
    required int proteinG,
    required int carbsG,
    required int fatsG,
  }) async {
    final data = await _post(
      query: _kMutationLogCustomMeal,
      variables: {
        'clientDate': clientDate,
        'name': name,
        'mealName': mealName,
        'calories': calories,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatsG': fatsG,
      },
      operation: 'logCustomMeal',
    );
    return MealLog.fromMap(data);
  }

  /// Borra un meal_log por id.
  Future<void> removeMealLog(String id) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({
        'query': _kMutationRemoveMealLog,
        'variables': {'id': id},
      }),
    );
    _decodeOrThrow(res);
  }

  // ─── Helpers privados ────────────────────────────────────────────

  Future<Map<String, dynamic>> _post({
    required String query,
    required Map<String, dynamic> variables,
    required String operation,
  }) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({'query': query, 'variables': variables}),
    );
    final json = _decodeOrThrow(res);
    final data = json['data'] as Map<String, dynamic>?;
    final m = data?[operation] as Map<String, dynamic>?;
    if (m == null) {
      throw MealLogRepositoryException(
        'Respuesta vacía para $operation',
        code: 'NO_DATA',
      );
    }
    return m;
  }

  Future<http.Response> _httpPost({
    required Session session,
    required String body,
  }) async {
    final url = Uri.parse(Env.graphqlUrl);
    try {
      return await http
          .post(
            url,
            headers: {
              'Authorization': 'Bearer ${session.accessToken}',
              'apikey': Env.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw MealLogRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }
  }

  Session _requireSession() {
    final s = Supabase.instance.client.auth.currentSession;
    if (s == null) {
      throw MealLogRepositoryException(
        'Sin sesión activa',
        code: 'UNAUTHENTICATED',
      );
    }
    return s;
  }

  Map<String, dynamic> _decodeOrThrow(http.Response res) {
    if (res.statusCode != 200) {
      throw MealLogRepositoryException(
        'HTTP ${res.statusCode}',
        code: 'HTTP_ERROR',
      );
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw MealLogRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }
    return json;
  }
}
