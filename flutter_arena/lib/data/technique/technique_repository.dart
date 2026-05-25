import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'technique.dart';

class TechniqueRepositoryException implements Exception {
  final String message;
  final String? code;
  TechniqueRepositoryException(this.message, {this.code});
  @override
  String toString() => 'TechniqueRepositoryException($code): $message';
}

const String _kQueryTechnique = r'''
  query ExerciseTechnique($workoutId: String!, $exerciseIndex: Int!) {
    exerciseTechnique(workoutId: $workoutId, exerciseIndex: $exerciseIndex) {
      exerciseName muscleGroup equipment level
      sets reps restSeconds
      steps warnings musclesWorked
      videoUrl videoSearchQuery
      imageUrls source coachTip
    }
  }
''';

/// Repositorio de técnica del ejercicio.
///
/// Usa `http.post` directo (no graphql_flutter) porque el endpoint llama a
/// Gemini bajo demanda y puede tardar 10-20s. graphql_flutter tiene un
/// `Stream.timeout` interno de 5s que dispara antes — mismo workaround que
/// usamos en PlanRepository.generate().
class TechniqueRepository {
  /// Acepta cualquier objeto ignorado (compat con providers que reciben
  /// GraphQLClient). El cliente HTTP se construye internamente.
  TechniqueRepository([Object? _]);

  Future<ExerciseTechnique> fetch({
    required String workoutId,
    required int exerciseIndex,
  }) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw TechniqueRepositoryException(
        'Sin sesión activa',
        code: 'UNAUTHENTICATED',
      );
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
            body: jsonEncode({
              'query': _kQueryTechnique,
              'variables': {
                'workoutId': workoutId,
                'exerciseIndex': exerciseIndex,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw TechniqueRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }

    if (res.statusCode != 200) {
      throw TechniqueRepositoryException(
        'HTTP ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}',
        code: 'HTTP_ERROR',
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      throw TechniqueRepositoryException('Respuesta no JSON: $e', code: 'PARSE');
    }

    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw TechniqueRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }

    final data = json['data'] as Map<String, dynamic>?;
    final m = data?['exerciseTechnique'] as Map<String, dynamic>?;
    if (m == null) {
      throw TechniqueRepositoryException('Respuesta vacía',
          code: 'NO_DATA');
    }
    return ExerciseTechnique.fromMap(m);
  }
}
