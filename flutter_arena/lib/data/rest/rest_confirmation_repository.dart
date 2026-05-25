import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';

class RestConfirmationRepositoryException implements Exception {
  final String message;
  final String? code;
  RestConfirmationRepositoryException(this.message, {this.code});
  @override
  String toString() => 'RestConfirmationRepositoryException($code): $message';
}

const String _kQueryMyRestConfirmations = r'''
  query MyRestConfirmations {
    myRestConfirmations
  }
''';

const String _kMutationConfirmRestDay = r'''
  mutation ConfirmRestDay($clientDate: String!) {
    confirmRestDay(clientDate: $clientDate)
  }
''';

const String _kMutationUnconfirmRestDay = r'''
  mutation UnconfirmRestDay($clientDate: String!) {
    unconfirmRestDay(clientDate: $clientDate)
  }
''';

/// Repositorio de "días confirmados como descanso". Persiste en backend
/// (tabla rest_day_confirmations) — no se pierde al cerrar la app.
class RestConfirmationRepository {
  RestConfirmationRepository([Object? _]);

  /// Trae todas las fechas (YYYY-MM-DD) en las que el user confirmó descanso.
  Future<Set<String>> fetchAll() async {
    final res = await _post(
      query: _kQueryMyRestConfirmations,
      variables: const {},
    );
    final list = res['data']?['myRestConfirmations'] as List?;
    if (list == null) return <String>{};
    return list.map((e) => e.toString()).toSet();
  }

  /// Marca una fecha como descanso confirmado. Idempotente.
  Future<void> confirm(String clientDate) async {
    await _post(
      query: _kMutationConfirmRestDay,
      variables: {'clientDate': clientDate},
    );
  }

  /// Quita la confirmación de una fecha. Idempotente.
  Future<void> unconfirm(String clientDate) async {
    await _post(
      query: _kMutationUnconfirmRestDay,
      variables: {'clientDate': clientDate},
    );
  }

  Future<Map<String, dynamic>> _post({
    required String query,
    required Map<String, dynamic> variables,
  }) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw RestConfirmationRepositoryException(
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
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw RestConfirmationRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }
    if (res.statusCode != 200) {
      throw RestConfirmationRepositoryException(
        'HTTP ${res.statusCode}',
        code: 'HTTP_ERROR',
      );
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw RestConfirmationRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }
    return json;
  }
}
