import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/auth/auth_repository.dart';

/// Cliente de Supabase (singleton inicializado en `main.dart`).
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Repositorio de auth.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(client: ref.watch(supabaseClientProvider));
});

/// Stream de eventos de auth (signIn, signOut, tokenRefreshed, etc).
final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Sesión actual derivada del stream.
final currentSessionProvider = Provider<Session?>((ref) {
  final state = ref.watch(authStateChangesProvider).valueOrNull;
  return state?.session ?? ref.watch(authRepositoryProvider).currentSession;
});

/// User actual (atajo).
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(currentSessionProvider)?.user;
});

/// Controlador para el botón "Continuar con Google".
/// Maneja loading + error state.
final signInControllerProvider =
    AsyncNotifierProvider<SignInController, void>(SignInController.new);

class SignInController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // No state inicial — solo reaccionamos a llamadas explícitas.
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    });
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
    });
  }
}
