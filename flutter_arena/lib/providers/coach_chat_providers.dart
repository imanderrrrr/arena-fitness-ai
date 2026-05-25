import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/coach/coach_chat_repository.dart';
import '../data/coach/coach_message.dart';
import 'auth_providers.dart';
import 'plan_providers.dart' show formatClientDate;

final coachChatRepositoryProvider = Provider<CoachChatRepository>((ref) {
  return CoachChatRepository();
});

/// Historial de mensajes del chat. Se re-fetcha cada vez que se invalida
/// (después de enviar o aplicar una acción).
final coachMessagesProvider =
    FutureProvider<List<CoachMessage>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.read(coachChatRepositoryProvider).fetchHistory(limit: 200);
});

/// Notifier para enviar un mensaje y aplicar acciones. Optimista: hace
/// invalidate del historial después de cada operación para que la UI se
/// rinda con los nuevos datos del backend.
class CoachChatNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<CoachMessage> send(String content) async {
    state = const AsyncLoading();
    try {
      final msg = await ref.read(coachChatRepositoryProvider).send(
            clientDate: formatClientDate(DateTime.now()),
            content: content,
          );
      ref.invalidate(coachMessagesProvider);
      state = const AsyncData(null);
      return msg;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> applyAction(String messageId) async {
    state = const AsyncLoading();
    try {
      await ref.read(coachChatRepositoryProvider).applyAction(
            messageId: messageId,
            clientDate: formatClientDate(DateTime.now()),
          );
      ref.invalidate(coachMessagesProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> clear() async {
    state = const AsyncLoading();
    try {
      await ref.read(coachChatRepositoryProvider).clear();
      ref.invalidate(coachMessagesProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final coachChatNotifierProvider =
    AsyncNotifierProvider<CoachChatNotifier, void>(CoachChatNotifier.new);
