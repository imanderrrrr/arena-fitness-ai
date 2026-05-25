import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class DetalleRutinaFuturaScreen extends ConsumerWidget {
  /// Id del workout a mostrar. Si es null, se usa el próximo workout del schedule.
  final String? workoutId;

  const DetalleRutinaFuturaScreen({super.key, this.workoutId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return planAsync.when(
      loading: () => _scaffoldShell(const Center(
          child: CircularProgressIndicator(color: ArenaTokens.primary))),
      error: (e, _) => _scaffoldShell(Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Error: $e',
              textAlign: TextAlign.center,
              style: ArenaText.subtitle(color: ArenaTokens.danger)),
        ),
      )),
      data: (plan) {
        final data = plan?.data;
        if (data == null) {
          return _scaffoldShell(const Center(child: Text('No hay plan activo.')));
        }

        // Resolver: workoutId explícito > primer upcoming.
        PlanWorkout? workout;
        UpcomingSnapshot? upcoming;
        if (workoutId != null) {
          workout = data.workoutById(workoutId!);
          // Si está en upcoming, lo usamos para mostrar "en X días".
          try {
            upcoming = data.upcoming?.firstWhere((u) => u.workout.id == workoutId);
          } catch (_) {
            upcoming = null;
          }
        } else {
          upcoming = data.upcoming?.isNotEmpty == true ? data.upcoming!.first : null;
          workout = upcoming?.workout;
        }

        if (workout == null) {
          return _scaffoldShell(Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('No encuentro ese workout en tu plan.',
                  textAlign: TextAlign.center,
                  style: ArenaText.subtitle()),
            ),
          ));
        }

        return _Detail(workout: workout, upcoming: upcoming);
      },
    );
  }

  Widget _scaffoldShell(Widget child) {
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

class _Detail extends StatelessWidget {
  final PlanWorkout workout;
  final UpcomingSnapshot? upcoming;
  const _Detail({required this.workout, this.upcoming});

  @override
  Widget build(BuildContext context) {
    final muscles =
        workout.exercises.map((e) => e.muscleGroup).toSet().toList();
    final whenLabel = upcoming == null
        ? null
        : upcoming!.daysFromNow == 1
            ? 'Mañana'
            : 'En ${upcoming!.daysFromNow} días';

    return DetailScaffold(
      title: upcoming?.day ?? workout.name,
      subtitle: workout.name,
      trailingIcon: LucideIcons.calendar,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (whenLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: ArenaTokens.primaryTint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(whenLabel,
                            style: ArenaText.cardTitle(
                                size: 11,
                                color: ArenaTokens.primaryPress)),
                      ),
                    const Spacer(),
                    Text(workout.focus,
                        style: ArenaText.subtitle().copyWith(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatChip(
                        icon: LucideIcons.dumbbell,
                        label: '${workout.exercises.length} ejercicios'),
                    const SizedBox(width: 12),
                    _StatChip(
                        icon: LucideIcons.timer,
                        label: '${workout.durationMin} min'),
                  ],
                ),
              ],
            ),
          ),
          if (upcoming?.notes != null) ...[
            const SizedBox(height: 14),
            CoachBand(
              icon: LucideIcons.sparkles,
              message: upcoming!.notes!,
            ),
          ],
          const SizedBox(height: 14),
          if (muscles.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final t in ['Todos', ...muscles])
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: t == 'Todos'
                          ? ArenaTokens.primary
                          : ArenaTokens.surface,
                      border: t == 'Todos'
                          ? null
                          : Border.all(color: ArenaTokens.border),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(t,
                        style: ArenaText.cardTitle(
                            size: 12,
                            color: t == 'Todos'
                                ? Colors.white
                                : ArenaTokens.ink)),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          for (final e in workout.exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ListRowCard(
                icon: LucideIcons.zap,
                title: e.name,
                subtitle: '${e.sets} × ${e.reps} · ${e.muscleGroup}',
              ),
            ),
        ],
      ),
      actions: [
        AppButton(
            label: 'Empezar ahora',
            onPressed: () => context.push(
                '/workout/active?workoutId=${workout.id}&exerciseIndex=0')),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: ArenaTokens.textSec),
        const SizedBox(width: 6),
        Text(label, style: ArenaText.subtitle().copyWith(fontSize: 12)),
      ],
    );
  }
}
