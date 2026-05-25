import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/coach/coach_tip_repository.dart';
import 'auth_providers.dart';
import 'plan_providers.dart' show formatClientDate;

final coachTipRepositoryProvider = Provider<CoachTipRepository>((ref) {
  return CoachTipRepository();
});

/// Tip diario del coach para hoy. El backend lo cachea por (user, día)
/// así que pedirlo varias veces el mismo día devuelve siempre el mismo.
///
/// La key es el `clientDate` (YYYY-MM-DD local del cliente) — cuando cambia
/// de día, el provider se invalida naturalmente porque la key cambia.
final dailyCoachTipProvider = FutureProvider<String>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  final clientDate = formatClientDate(DateTime.now());
  return ref.read(coachTipRepositoryProvider).fetchDailyTip(
        clientDate: clientDate,
      );
});
