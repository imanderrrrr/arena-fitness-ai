import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';

class CoachTipRepositoryException implements Exception {
  final String message;
  final String? code;
  CoachTipRepositoryException(this.message, {this.code});
  @override
  String toString() => 'CoachTipRepositoryException($code): $message';
}

const String _kQueryDailyCoachTip = r'''
  query DailyCoachTip($clientDate: String!) {
    dailyCoachTip(clientDate: $clientDate)
  }
''';

/// Repositorio del tip diario del coach. HTTP directo con 60s timeout
/// porque la primera llamada del día involucra una generación con LLM.
class CoachTipRepository {
  CoachTipRepository([Object? _]);

  /// Devuelve el tip diario del coach para el `clientDate` (YYYY-MM-DD).
  /// Server-side se cachea por (user, fecha) en `daily_coach_tips`.
  Future<String> fetchDailyTip({required String clientDate}) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw CoachTipRepositoryException(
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
              'query': _kQueryDailyCoachTip,
              'variables': {'clientDate': clientDate},
            }),
          )
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw CoachTipRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }

    if (res.statusCode != 200) {
      throw CoachTipRepositoryException(
        'HTTP ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}',
        code: 'HTTP_ERROR',
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      throw CoachTipRepositoryException(
        'Respuesta no JSON: $e',
        code: 'PARSE',
      );
    }

    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw CoachTipRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }

    final data = json['data'] as Map<String, dynamic>?;
    final tip = data?['dailyCoachTip'] as String?;
    if (tip == null) {
      throw CoachTipRepositoryException('Tip vacío', code: 'NO_DATA');
    }
    return tip;
  }
}
