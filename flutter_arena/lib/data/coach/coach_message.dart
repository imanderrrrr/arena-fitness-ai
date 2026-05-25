/// Un mensaje en la conversación con la Coach IA.
class CoachMessage {
  final String id;

  /// 'user' o 'assistant'.
  final String role;
  final String content;

  /// Si el assistant propone un ajuste al entreno, viene en action.
  /// null en mensajes del user y en assistant que solo conversa.
  final CoachAction? action;

  /// ISO timestamp.
  final String createdAt;

  const CoachMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.action,
    required this.createdAt,
  });

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';

  factory CoachMessage.fromMap(Map<String, dynamic> m) => CoachMessage(
        id: m['id'] as String,
        role: m['role'] as String,
        content: m['content'] as String,
        action: m['action'] == null
            ? null
            : CoachAction.fromMap(m['action'] as Map<String, dynamic>),
        createdAt: m['createdAt'] as String,
      );
}

/// Acción propuesta por la IA para modificar el entreno de hoy.
class CoachAction {
  /// 'adjust_workout' | 'reduce_volume' | 'extra_rest' | 'swap_exercise'.
  final String type;

  /// Una línea para el botón "Aplicar".
  final String summary;

  /// Detalle largo (opcional).
  final String? details;

  /// ¿Ya fue aplicada por el usuario? (Hay un workout_adjustments para hoy
  /// con source_message_id == mensaje).
  final bool isApplied;

  const CoachAction({
    required this.type,
    required this.summary,
    required this.details,
    required this.isApplied,
  });

  factory CoachAction.fromMap(Map<String, dynamic> m) => CoachAction(
        type: m['type'] as String,
        summary: m['summary'] as String,
        details: m['details'] as String?,
        isApplied: m['isApplied'] as bool? ?? false,
      );
}
