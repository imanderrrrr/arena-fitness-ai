import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/session/session.dart';
import '../data/session/session_repository.dart';
import 'auth_providers.dart';
import 'plan_providers.dart';
import 'profile_providers.dart';

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return SessionRepository(ref.watch(graphqlClientProvider));
});

/// Sesión in_progress del usuario, si existe.
final activeSessionProvider =
    FutureProvider<WorkoutSession?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(sessionRepositoryProvider).fetchActive();
});

/// Historial: últimas N sesiones (completed + abandoned).
final sessionHistoryProvider =
    FutureProvider<List<WorkoutSession>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(sessionRepositoryProvider).fetchHistory(limit: 30);
});

/// Stats agregadas calculadas server-side a partir del clientDate.
final sessionStatsProvider = FutureProvider<SessionStats>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return SessionStats.empty;
  final clientDate = formatClientDate(DateTime.now());
  return ref.watch(sessionRepositoryProvider).fetchStats(clientDate);
});

/// Sesiones en un rango. Familia parametrizada por (startDate, endDate) ISO.
final sessionsBetweenProvider = FutureProvider.family<
    List<WorkoutSession>, ({String start, String end})>((ref, range) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref
      .watch(sessionRepositoryProvider)
      .fetchBetween(startDate: range.start, endDate: range.end);
});

/// Sesión por ID. Útil para SessionCompleteScreen.
final sessionByIdProvider =
    FutureProvider.family<WorkoutSession?, String>((ref, id) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(sessionRepositoryProvider).fetchById(id);
});
