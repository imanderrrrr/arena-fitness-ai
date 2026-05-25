import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';

class VerCambiarEjerciciosScreen extends ConsumerWidget {
  /// Workout a mostrar. Si es null, usa el workout de hoy resuelto por el backend.
  final String? workoutId;

  const VerCambiarEjerciciosScreen({super.key, this.workoutId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return planAsync.when(
      loading: () => const _Scaffold(child: Center(child: CircularProgressIndicator())),
      error: (e, _) => _Scaffold(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error: $e',
                textAlign: TextAlign.center,
                style: ArenaText.subtitle(color: ArenaTokens.danger)),
          ),
        ),
      ),
      data: (plan) {
        final data = plan?.data;
        if (data == null) {
          return const _Scaffold(
            child: Center(child: Text('No hay plan activo.')),
          );
        }
        final workout = workoutId != null
            ? data.workoutById(workoutId!)
            : data.today?.workout;
        if (workout == null) {
          return _Scaffold(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  workoutId == null
                      ? 'Hoy no hay entrenamiento (día de descanso).'
                      : 'No encuentro ese workout en tu plan.',
                  textAlign: TextAlign.center,
                  style: ArenaText.subtitle(),
                ),
              ),
            ),
          );
        }
        return _ExerciseListView(workout: workout);
      },
    );
  }
}

class _ExerciseListView extends StatelessWidget {
  final PlanWorkout workout;
  const _ExerciseListView({required this.workout});

  @override
  Widget build(BuildContext context) {
    final muscles =
        workout.exercises.map((e) => e.muscleGroup).toSet().toList();

    return DetailScaffold(
      title: workout.name,
      subtitle:
          '${workout.focus} · ${workout.exercises.length} ejercicios · ${workout.durationMin} min',
      trailingIcon: LucideIcons.search,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (muscles.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final m in ['Todos', ...muscles])
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: m == 'Todos'
                          ? ArenaTokens.primary
                          : ArenaTokens.surface,
                      border: m == 'Todos'
                          ? null
                          : Border.all(color: ArenaTokens.border),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(m,
                        style: ArenaText.cardTitle(
                            size: 13,
                            color: m == 'Todos'
                                ? Colors.white
                                : ArenaTokens.ink)),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          for (var i = 0; i < workout.exercises.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => context.push(
                    '/workout/active?workoutId=${workout.id}&exerciseIndex=$i'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: ArenaTokens.surface,
                    border: Border.all(color: ArenaTokens.border),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                            color: ArenaTokens.inset,
                            borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        child: Text('${i + 1}',
                            style: ArenaText.cardTitle(size: 13)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(workout.exercises[i].name,
                                style: ArenaText.cardTitle(size: 14)),
                            const SizedBox(height: 2),
                            Text(
                              '${workout.exercises[i].sets} × ${workout.exercises[i].reps} · ${workout.exercises[i].muscleGroup}',
                              style: ArenaText.subtitle()
                                  .copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(LucideIcons.chevronRight,
                          size: 18, color: ArenaTokens.textFaint),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      actions: [
        AppButton(label: 'Listo', onPressed: () => context.pop()),
      ],
    );
  }
}

class _Scaffold extends StatelessWidget {
  final Widget child;
  const _Scaffold({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      appBar: AppBar(
        backgroundColor: ArenaTokens.bg,
        elevation: 0,
        leading: const BackButton(color: ArenaTokens.ink),
      ),
      body: SafeArea(child: child),
    );
  }
}
