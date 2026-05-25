import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/plan/plan.dart';
import '../data/plan/plan_repository.dart';
import 'auth_providers.dart';
import 'profile_providers.dart';

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(ref.watch(graphqlClientProvider));
});

/// Plan sin campos derivados — barato y reusable post-generate.
/// Lo consume `PlanReadyScreen` (no necesita "qué workout es hoy").
final currentPlanProvider = FutureProvider<Plan?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(planRepositoryProvider).fetchCurrent();
});

/// Fecha local del cliente en formato `YYYY-MM-DD`.
///
/// Es **el único hecho del entorno** que la app reporta al backend para que
/// éste decida qué workout/estado le corresponde. No es una decisión —
/// es información sobre el reloj del usuario.
String formatClientDate(DateTime now) {
  final d = now.toLocal();
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Plan + decisiones derivadas (today/upcoming/weekStatus) calculadas
/// por el backend a partir de la fecha local que reporta este cliente.
///
/// Para refrescar después de medianoche o tras un cambio de plan:
///   `ref.invalidate(currentPlanWithTodayProvider)`.
final currentPlanWithTodayProvider = FutureProvider<Plan?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final clientDate = formatClientDate(DateTime.now());
  return ref.watch(planRepositoryProvider).fetchCurrentForDate(clientDate);
});

/// Atajo: snapshot del día actual (decisión del backend).
final todayWorkoutProvider = Provider<AsyncValue<TodaySnapshot?>>((ref) {
  return ref
      .watch(currentPlanWithTodayProvider)
      .whenData((p) => p?.data?.today);
});

/// Atajo: próximos workouts (decisión del backend).
final upcomingWorkoutsProvider =
    Provider<AsyncValue<List<UpcomingSnapshot>>>((ref) {
  return ref
      .watch(currentPlanWithTodayProvider)
      .whenData((p) => p?.data?.upcoming ?? const <UpcomingSnapshot>[]);
});

/// Atajo: estado de los 7 días (decisión del backend).
final weekStatusProvider = Provider<AsyncValue<List<WeekDayStatus>>>((ref) {
  return ref
      .watch(currentPlanWithTodayProvider)
      .whenData((p) => p?.data?.weekStatus ?? const <WeekDayStatus>[]);
});
