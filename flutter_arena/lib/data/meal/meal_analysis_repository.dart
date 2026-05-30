import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'meal_analysis.dart';

class MealAnalysisRepositoryException implements Exception {
  final String message;
  final String? code;
  MealAnalysisRepositoryException(this.message, {this.code});
  @override
  String toString() => 'MealAnalysisRepositoryException($code): $message';
}

const String _kMutationAnalyzeMealPhoto = r'''
  mutation AnalyzeMealPhoto($imageBase64: String!, $mimeType: String) {
    analyzeMealPhoto(imageBase64: $imageBase64, mimeType: $mimeType) {
      isFood
      dishName
      portionDescription
      confidence
      calories
      proteinG
      carbsG
      fatsG
      components { name quantity calories }
    }
  }
''';

/// Repositorio del análisis de comida por foto. HTTP directo contra el
/// GraphQL (mismo workaround del timeout interno de graphql_flutter que usan
/// los otros repos): 60s porque Gemini Vision puede tardar 10-20s.
///
/// El cliente solo transporta la foto en base64; TODA la estimación (qué
/// comida, qué macros) la decide el backend.
class MealAnalysisRepository {
  MealAnalysisRepository();

  /// Analiza una foto y devuelve la estimación nutricional.
  ///
  /// [imageBase64] son los bytes de la imagen ya comprimida, en base64 sin el
  /// prefijo `data:`. [mimeType] default 'image/jpeg'.
  Future<MealAnalysis> analyze({
    required String imageBase64,
    String mimeType = 'image/jpeg',
  }) async {
    final session = _requireSession();
    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(Env.graphqlUrl),
            headers: {
              'Authorization': 'Bearer ${session.accessToken}',
              'apikey': Env.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'query': _kMutationAnalyzeMealPhoto,
              'variables': {
                'imageBase64': imageBase64,
                'mimeType': mimeType,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw MealAnalysisRepositoryException('Error de red: $e', code: 'NETWORK');
    }

    final json = _decodeOrThrow(res);
    final data = (json['data'] as Map<String, dynamic>?)?['analyzeMealPhoto']
        as Map<String, dynamic>?;
    if (data == null) {
      throw MealAnalysisRepositoryException(
        'Respuesta vacía del análisis',
        code: 'NO_DATA',
      );
    }
    return MealAnalysis.fromMap(data);
  }

  // ─── Helpers privados ──────────────────────────────────────────

  Session _requireSession() {
    final s = Supabase.instance.client.auth.currentSession;
    if (s == null) {
      throw MealAnalysisRepositoryException(
        'Sin sesión activa',
        code: 'UNAUTHENTICATED',
      );
    }
    return s;
  }

  Map<String, dynamic> _decodeOrThrow(http.Response res) {
    if (res.statusCode != 200) {
      throw MealAnalysisRepositoryException(
        'HTTP ${res.statusCode}',
        code: 'HTTP_ERROR',
      );
    }
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      throw MealAnalysisRepositoryException(
        'Respuesta no JSON: $e',
        code: 'PARSE',
      );
    }
    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw MealAnalysisRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }
    return json;
  }
}
