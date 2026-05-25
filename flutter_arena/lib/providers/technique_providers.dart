import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/plan/plan.dart';
import '../data/technique/technique.dart';
import '../data/technique/technique_repository.dart';
import 'auth_providers.dart';

final techniqueRepositoryProvider = Provider<TechniqueRepository>((ref) {
  // El repository usa http directo; no necesita el GraphQLClient.
  return TechniqueRepository();
});

/// Técnica de un ejercicio. Family: (workoutId, exerciseIndex).
/// Cacheado server-side por exercise_name (compartido entre usuarios).
final exerciseTechniqueProvider = FutureProvider.family<
    ExerciseTechnique,
    ({String workoutId, int exerciseIndex})>((ref, args) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    throw Exception('No hay sesión activa');
  }
  return ref.read(techniqueRepositoryProvider).fetch(
        workoutId: args.workoutId,
        exerciseIndex: args.exerciseIndex,
      );
});

/// Pre-warm: lanza fire-and-forget las queries de técnica para todos los
/// ejercicios de un workout. Como los providers son family + auto-cacheados
/// por args, las cargas subsecuentes son instantáneas. El cache server-side
/// (exercise_techniques) hace que cualquier usuario que ya pidió el mismo
/// ejercicio antes vuelva sin llamada a Gemini.
///
/// Esto NO es decisión de negocio (qué ejercicios precargar lo decide el
/// backend via plan.today/upcoming); es solo transporte de datos.
void prefetchWorkoutTechniques(WidgetRef ref, PlanWorkout workout) {
  for (var i = 0; i < workout.exercises.length; i++) {
    // ref.read inicia el future; el resultado queda cacheado en el provider.
    // Si falla, no propagamos error (es prefetch).
    ref.read(
      exerciseTechniqueProvider(
        (workoutId: workout.id, exerciseIndex: i),
      ).future,
    ).catchError((_) => const ExerciseTechnique(
          exerciseName: '',
          muscleGroup: '',
          sets: 0,
          reps: '',
          restSeconds: 0,
          steps: [],
          warnings: [],
          musclesWorked: [],
          videoSearchQuery: '',
        ));
  }
}
