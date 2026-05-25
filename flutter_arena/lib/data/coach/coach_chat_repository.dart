import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import 'coach_message.dart';

class CoachChatRepositoryException implements Exception {
  final String message;
  final String? code;
  CoachChatRepositoryException(this.message, {this.code});
  @override
  String toString() => 'CoachChatRepositoryException($code): $message';
}

const String _kMessageFields = r'''
  id role content createdAt
  action { type summary details isApplied }
''';

final String _kQueryHistory = '''
  query MyCoachMessages(\$limit: Int) {
    myCoachMessages(limit: \$limit) {
      $_kMessageFields
    }
  }
''';

final String _kMutationSend = '''
  mutation SendCoachMessage(\$clientDate: String!, \$content: String!) {
    sendCoachMessage(clientDate: \$clientDate, content: \$content) {
      $_kMessageFields
    }
  }
''';

const String _kMutationApply = r'''
  mutation ApplyCoachAction($messageId: ID!, $clientDate: String!) {
    applyCoachAction(messageId: $messageId, clientDate: $clientDate)
  }
''';

const String _kMutationClear = r'''
  mutation ClearCoachChat { clearCoachChat }
''';

/// Repositorio del chat con la Coach IA. Toda la lógica (LLM, persistencia,
/// estructura de la acción) vive en el backend. El cliente solo transporta.
class CoachChatRepository {
  CoachChatRepository();

  Future<List<CoachMessage>> fetchHistory({int limit = 100}) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({
        'query': _kQueryHistory,
        'variables': {'limit': limit},
      }),
      timeoutSeconds: 15,
    );
    final json = _decodeOrThrow(res);
    final list =
        (json['data'] as Map<String, dynamic>?)?['myCoachMessages'] as List?;
    if (list == null) return const [];
    return list
        .map((e) => CoachMessage.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Envía un mensaje y espera a que la IA responda. Hasta 60s porque Qwen
  /// puede tardar para mensajes con contexto largo.
  Future<CoachMessage> send({
    required String clientDate,
    required String content,
  }) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({
        'query': _kMutationSend,
        'variables': {'clientDate': clientDate, 'content': content},
      }),
      timeoutSeconds: 60,
    );
    final json = _decodeOrThrow(res);
    final data =
        (json['data'] as Map<String, dynamic>?)?['sendCoachMessage']
            as Map<String, dynamic>?;
    if (data == null) {
      throw CoachChatRepositoryException(
        'Respuesta vacía del servidor',
        code: 'NO_DATA',
      );
    }
    return CoachMessage.fromMap(data);
  }

  Future<void> applyAction({
    required String messageId,
    required String clientDate,
  }) async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({
        'query': _kMutationApply,
        'variables': {'messageId': messageId, 'clientDate': clientDate},
      }),
      timeoutSeconds: 15,
    );
    _decodeOrThrow(res);
  }

  Future<void> clear() async {
    final session = _requireSession();
    final res = await _httpPost(
      session: session,
      body: jsonEncode({'query': _kMutationClear}),
      timeoutSeconds: 15,
    );
    _decodeOrThrow(res);
  }

  // ─── HTTP helpers ────────────────────────────────────────────────

  Future<http.Response> _httpPost({
    required Session session,
    required String body,
    int timeoutSeconds = 15,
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
          .timeout(Duration(seconds: timeoutSeconds));
    } catch (e) {
      throw CoachChatRepositoryException(
        'Error de red: $e',
        code: 'NETWORK',
      );
    }
  }

  Session _requireSession() {
    final s = Supabase.instance.client.auth.currentSession;
    if (s == null) {
      throw CoachChatRepositoryException(
        'Sin sesión activa',
        code: 'UNAUTHENTICATED',
      );
    }
    return s;
  }

  Map<String, dynamic> _decodeOrThrow(http.Response res) {
    if (res.statusCode != 200) {
      throw CoachChatRepositoryException(
        'HTTP ${res.statusCode}',
        code: 'HTTP_ERROR',
      );
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['errors'] != null) {
      final errors = json['errors'] as List;
      final first = errors.first as Map<String, dynamic>;
      throw CoachChatRepositoryException(
        first['message'] as String? ?? 'GraphQL error',
        code: (first['extensions'] as Map<String, dynamic>?)?['code']
            as String?,
      );
    }
    return json;
  }
}
