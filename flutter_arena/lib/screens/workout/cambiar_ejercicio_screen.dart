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

enum _ChangeReason { dolor, sinEquipo, aburrido, otro }

extension _ReasonLabel on _ChangeReason {
  String get label => switch (this) {
        _ChangeReason.dolor => 'Me duele',
        _ChangeReason.sinEquipo => 'No tengo equipo',
        _ChangeReason.aburrido => 'Aburrido',
        _ChangeReason.otro => 'Otro',
      };

  /// Mensaje del coach contextual a la razón seleccionada.
  /// Solo aparece si el usuario explícitamente seleccionó. Sin mocks.
  String coachMessage(String muscleGroup) => switch (this) {
        _ChangeReason.dolor =>
          'Ok, registramos la molestia. Las alternativas que te muestro abajo son del mismo grupo ($muscleGroup) pero con menos carga en la articulación.',
        _ChangeReason.sinEquipo =>
          'Sin equipo, sin drama. Te paso opciones con peso corporal o equipamiento mínimo.',
        _ChangeReason.aburrido =>
          'Cambiar el estímulo está bien. Las alternativas trabajan el mismo grupo desde otro ángulo.',
        _ChangeReason.otro =>
          'Elegí la alternativa que más te cierre.',
      };
}

class CambiarEjercicioScreen extends ConsumerStatefulWidget {
  final String? workoutId;
  final int exerciseIndex;
  const CambiarEjercicioScreen({
    super.key,
    this.workoutId,
    this.exerciseIndex = 0,
  });

  @override
  ConsumerState<CambiarEjercicioScreen> createState() =>
      _CambiarEjercicioScreenState();
}

class _CambiarEjercicioScreenState
    extends ConsumerState<CambiarEjercicioScreen> {
  _ChangeReason? _reason;
  int? _selectedAlternativeIdx;

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return planAsync.when(
      loading: () => const DetailScaffold(
        title: 'Cambiar ejercicio',
        body: SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator(color: ArenaTokens.primary)),
        ),
        actions: [],
      ),
      error: (e, _) => DetailScaffold(
        title: 'Cambiar ejercicio',
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Error: $e',
              style: ArenaText.subtitle(color: ArenaTokens.danger)),
        ),
        actions: const [],
      ),
      data: (plan) {
        final data = plan?.data;
        if (data == null) {
          return const DetailScaffold(
            title: 'Cambiar ejercicio',
            body: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay plan activo.'),
            ),
            actions: [],
          );
        }
        final workout = widget.workoutId != null
            ? data.workoutById(widget.workoutId!)
            : data.today?.workout;
        if (workout == null || workout.exercises.isEmpty) {
          return const DetailScaffold(
            title: 'Cambiar ejercicio',
            body: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No encuentro el workout.'),
            ),
            actions: [],
          );
        }
        final idx = widget.exerciseIndex.clamp(0, workout.exercises.length - 1);
        final exercise = workout.exercises[idx];
        return _Content(
          exercise: exercise,
          reason: _reason,
          selectedAlternativeIdx: _selectedAlternativeIdx,
          onReasonChange: (r) => setState(() => _reason = r),
          onAlternativeSelect: (i) =>
              setState(() => _selectedAlternativeIdx = i),
          onConfirm: _selectedAlternativeIdx == null
              ? null
              : () {
                  // TODO Fase 4: persistir el cambio a la sesión activa.
                  // Por ahora cerramos y el ejercicio actual sigue siendo el del plan.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Cambio de ejercicio durante la sesión llega en una próxima versión.',
                      ),
                    ),
                  );
                  context.pop();
                },
          onCancel: () => context.pop(),
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  final PlanExercise exercise;
  final _ChangeReason? reason;
  final int? selectedAlternativeIdx;
  final ValueChanged<_ChangeReason> onReasonChange;
  final ValueChanged<int> onAlternativeSelect;
  final VoidCallback? onConfirm;
  final VoidCallback onCancel;

  const _Content({
    required this.exercise,
    required this.reason,
    required this.selectedAlternativeIdx,
    required this.onReasonChange,
    required this.onAlternativeSelect,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final alts = exercise.alternatives;
    return DetailScaffold(
      title: 'Cambiar ejercicio',
      subtitle: 'Sustituyo el actual por una alternativa similar',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSection(
            title: 'Actual',
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                border: Border.all(color: ArenaTokens.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                        color: ArenaTokens.inset,
                        borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: const Icon(LucideIcons.dumbbell,
                        size: 24, color: ArenaTokens.carbon),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exercise.name,
                            style: ArenaText.cardTitle(size: 16)),
                        const SizedBox(height: 2),
                        Text(exercise.muscleGroup,
                            style: ArenaText.subtitle().copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: '¿Por qué cambiarlo?',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in _ChangeReason.values)
                  GestureDetector(
                    onTap: () => onReasonChange(r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: reason == r
                            ? ArenaTokens.primary
                            : ArenaTokens.surface,
                        border: Border.all(
                          color: reason == r
                              ? ArenaTokens.primary
                              : ArenaTokens.border,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        r.label,
                        style: ArenaText.cardTitle(
                          size: 13,
                          color: reason == r
                              ? Colors.white
                              : ArenaTokens.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Coach band solo si hay razón seleccionada.
          if (reason != null) ...[
            const SizedBox(height: 14),
            CoachBand(
              icon: LucideIcons.messageCircle,
              message: reason!.coachMessage(exercise.muscleGroup),
            ),
          ],
          const SizedBox(height: 14),
          if (alts.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ArenaTokens.inset,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Este ejercicio no tiene alternativas registradas en tu plan.',
                style: ArenaText.subtitle().copyWith(fontSize: 13),
              ),
            )
          else
            DetailSection(
              title: 'Alternativas',
              child: Column(
                children: [
                  for (var i = 0; i < alts.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: () => onAlternativeSelect(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: ArenaTokens.surface,
                            border: Border.all(
                              color: selectedAlternativeIdx == i
                                  ? ArenaTokens.primary
                                  : ArenaTokens.border,
                              width: selectedAlternativeIdx == i ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: selectedAlternativeIdx == i
                                      ? ArenaTokens.primaryTint
                                      : ArenaTokens.inset,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.dumbbell,
                                  size: 18,
                                  color: selectedAlternativeIdx == i
                                      ? ArenaTokens.primaryPress
                                      : ArenaTokens.carbon,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  alts[i],
                                  style: ArenaText.cardTitle(size: 14),
                                ),
                              ),
                              if (selectedAlternativeIdx == i)
                                const Icon(LucideIcons.checkCircle,
                                    size: 20, color: ArenaTokens.primary),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        AppButton(
          label: 'Confirmar cambio',
          onPressed: onConfirm,
        ),
        AppButton(
          label: 'Cancelar',
          variant: AppButtonVariant.ghost,
          onPressed: onCancel,
        ),
      ],
    );
  }
}
