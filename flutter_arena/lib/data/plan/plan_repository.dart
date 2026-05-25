import 'dart:convert';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'plan.dart';

class PlanRepositoryException implements Exception {
  final String message;
  final String? code;
  PlanRepositoryException(this.message, {this.code});
  @override
  String toString() => 'PlanRepositoryException($code): $message';
}

// Fragmento reutilizable para los campos "estáticos" del workout.
const String _workoutFields = r'''
  id name focus durationMin
  exercises {
    name muscleGroup sets reps restSeconds techniqueNotes alternatives
    suggestedWeightKg
  }
''';

// Campos del plan SIN los derivados (today/upcoming/weekStatus).
// Lo usa la mutation generatePlan — ese resultado se descarta del lado del
// cliente igual (PlanLoadingScreen re-consulta myPlan), así que evitamos
// forzar al backend a pedir clientDate cuando recién se generó el plan.
const String _planFieldsBase = r'''
  id
  generatedAt
  status
  errorMessage
  data {
    summary { headline motivation dailyCalories weeklyWorkouts }
    weeklySchedule { day workoutId restDay notes }
    workouts {
      id name focus durationMin
      exercises {
        name muscleGroup sets reps restSeconds techniqueNotes alternatives
        suggestedWeightKg
      }
    }
    nutrition {
      dailyCalories proteinG carbsG fatsG
      meals { name calories suggestions }
    }
    coach { tone openingMessage }
  }
''';

// Query con campos derivados: el cliente reporta clientDate y el backend
// decide qué workout corresponde a hoy, qué viene después y el estado de la semana.
final String _kQueryMyPlanWithToday = '''
  query MyPlanWithToday(\$date: String!) {
    myPlan {
      id
      generatedAt
      status
      errorMessage
      data {
        summary { headline motivation dailyCalories weeklyWorkouts }
        weeklySchedule { day workoutId restDay notes }
        workouts { $_workoutFields }
        nutrition {
          dailyCalories proteinG carbsG fatsG
          meals { name calories suggestions }
        }
        coach { tone openingMessage }
        today(clientDate: \$date) {
          day dayShort dayIndex isRestDay notes
          activeSessionId completedSessionId
          workout { $_workoutFields }
        }
        upcoming(clientDate: \$date, limit: 3) {
          day daysFromNow notes
          workout { $_workoutFields }
        }
        weekStatus(clientDate: \$date) {
          day dayShort dayIndex isRestDay isToday isPast
          isCompleted sessionId
          workout { id name focus durationMin }
        }
      }
    }
  }
''';

final String _kQueryMyPlan = '''
  query MyPlan {
    myPlan {
      $_planFieldsBase
    }
  }
''';

final String _kMutationGeneratePlan = '''
  mutation GeneratePlan {
    generatePlan {
      $_planFieldsBase
    }
  }
''';

class PlanRepository {
  PlanRepository(this._client);
  final GraphQLClient _client;

  /// Devuelve el plan activo más reciente sin campos derivados.
  /// Útil cuando solo se necesita el "summary/coach" (ej: PlanReadyScreen).
  Future<Plan?> fetchCurrent() async {
    final result = await _client.query(QueryOptions(
      document: gql(_kQueryMyPlan),
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    return _planFromResult(result);
  }

  /// Devuelve el plan + decisiones derivadas (today/upcoming/weekStatus)
  /// calculadas por el backend a partir de [clientDate] (YYYY-MM-DD local).
  Future<Plan?> fetchCurrentForDate(String clientDate) async {
    final result = await _client.query(QueryOptions(
      document: gql(_kQueryMyPlanWithToday),
      variables: {'date': clientDate},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    return _planFromResult(result);
  }

  Plan? _planFromResult(QueryResult result) {
    if (result.hasException) {
      final code =
          result.exception?.graphqlErrors.firstOrNull?.extensions?['code'];
      if (code == 'UNAUTHENTICATED') return null;
      throw PlanRepositoryException(
        result.exception?.graphqlErrors.firstOrNull?.message ??
            result.exception.toString(),
        code: code as String?,
      );
    }
    final m = result.data?['myPlan'];
    if (m == null) return null;
    return Plan.fromMap(m as Map<String, dynamic>);
  }

  /// Genera un plan nuevo. Usa HTTP directo (no graphql_flutter) para evitar
  /// un bug de `Stream.timeout` interno que dispara antes de que Gemini
  /// responda (~5-15s). Timeout explícito a 90s.
  Future<Plan> generate() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw PlanRepositoryException('Sin sesión activa', code: 'UNAUTHENTICATED');
    }

    final url = Uri.parse(Env.graphqlUrl);
    final http.Response res;
    try {
      res = await http
          .post(
            url,
            headers: {
              'Authorization': 'Bearer ${session.accessToken}',
              'apikey': Env.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'query': _kMutationGeneratePlan}),
          )
          .timeout(const Duration(seconds: 90));
    } catch (e) {
      throw PlanRepositoryException('Error de red: $e', code: 'NETWORK');
    }

    if (res.statusCode != 200) {
      throw PlanRepositoryException(
        'HTTP ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}',
        code: 'HTTP_ERROR',
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      throw PlanRepositoryException('Respuesta no JSON: $e', code: 'PARSE');
    }

    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final firstErr = errors.first as Map<String, dynamic>;
      throw PlanRepositoryException(
        firstErr['message'] as String? ?? 'GraphQL error',
        code: (firstErr['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }

    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw PlanRepositoryException('GraphQL data nula', code: 'NO_DATA');
    }
    final planMap = data['generatePlan'] as Map<String, dynamic>?;
    if (planMap == null) {
      throw PlanRepositoryException('generatePlan nula', code: 'NO_PLAN');
    }
    return Plan.fromMap(planMap);
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
