import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/rest/rest_confirmation_repository.dart';
import 'auth_providers.dart';

final restConfirmationRepositoryProvider =
    Provider<RestConfirmationRepository>((ref) {
  return RestConfirmationRepository();
});

/// Set de fechas (YYYY-MM-DD) que el usuario marcó como descanso confirmado.
/// Persistido en backend — sobrevive cierres de app, instalaciones nuevas y
/// múltiples devices.
final restConfirmedDatesProvider =
    FutureProvider<Set<String>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return <String>{};
  return ref.read(restConfirmationRepositoryProvider).fetchAll();
});

/// Notifier para confirmar/desconfirmar el descanso de un día específico.
/// Después de cada operación invalida `restConfirmedDatesProvider` para
/// refrescar el estado en toda la app.
class RestConfirmationNotifier
    extends FamilyAsyncNotifier<void, String /* clientDate */> {
  @override
  Future<void> build(String clientDate) async {}

  Future<void> confirm() async {
    final clientDate = arg;
    state = const AsyncLoading();
    try {
      await ref.read(restConfirmationRepositoryProvider).confirm(clientDate);
      ref.invalidate(restConfirmedDatesProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> unconfirm() async {
    final clientDate = arg;
    state = const AsyncLoading();
    try {
      await ref.read(restConfirmationRepositoryProvider).unconfirm(clientDate);
      ref.invalidate(restConfirmedDatesProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final restConfirmationNotifierProvider =
    AsyncNotifierProvider.family<RestConfirmationNotifier, void, String>(
  RestConfirmationNotifier.new,
);
