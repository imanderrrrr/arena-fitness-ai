import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../data/session/session.dart';
import '../../data/session/session_repository.dart';
import '../../providers/plan_providers.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Sesión activa de un ejercicio. El backend define qué ejercicio es,
/// cuántos sets, qué reps y cuánto descanso entre series. Cada serie
/// completada se reporta vía `logSet`; al cerrar la sesión se llama
/// `completeSession`.
class ExerciseActiveScreen extends ConsumerStatefulWidget {
  final String? sessionId;
  final String? workoutId;
  final int exerciseIndex;

  const ExerciseActiveScreen({
    super.key,
    this.sessionId,
    this.workoutId,
    this.exerciseIndex = 0,
  });

  @override
  ConsumerState<ExerciseActiveScreen> createState() =>
      _ExerciseActiveScreenState();
}

class _ExerciseActiveScreenState
    extends ConsumerState<ExerciseActiveScreen> {
  /// `null` mientras inicializamos la sesión por primera vez.
  String? _sessionId;
  bool _starting = false;
  String? _startError;

  /// Estado local del set actual — efímero, solo UX.
  int _currentSet = 1;
  int? _reps;
  double _weight = 0;
  bool _loggingSet = false;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _sessionId = widget.sessionId;
  }

  Future<void> _ensureSession(PlanWorkout workout) async {
    if (_sessionId != null || _starting) return;
    _starting = true;
    try {
      final repo = ref.read(sessionRepositoryProvider);
      final clientDate = formatClientDate(DateTime.now());
      WorkoutSession session;
      try {
        session = await repo.start(
          workoutId: workout.id,
          clientDate: clientDate,
        );
      } on SessionRepositoryException catch (e) {
        if (e.code != 'SESSION_ALREADY_ACTIVE') rethrow;
        // Ya hay una sesión activa — reusamos esa en vez de fallar.
        final active = await repo.fetchActive();
        if (active == null) rethrow;
        session = active;
      }
      if (!mounted) return;
      setState(() => _sessionId = session.id);
      ref.invalidate(activeSessionProvider);
      ref.invalidate(currentPlanWithTodayProvider);
      // Re-navegar con sessionId en URL para que el reload restaure estado.
      // Si la sesión activa es de OTRO workout, navegamos a ese workout.
      final targetWorkoutId = session.workoutId;
      final url =
          '/workout/active?sessionId=${session.id}&workoutId=$targetWorkoutId&exerciseIndex=${widget.exerciseIndex}';
      context.go(url);
    } on SessionRepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _startError = e.message);
    } finally {
      _starting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return planAsync.when(
      loading: () => const _Shell(
        child: Center(child: CircularProgressIndicator(color: ArenaTokens.primary)),
      ),
      error: (e, _) => _Shell(child: _Error(message: e.toString())),
      data: (plan) {
        final data = plan?.data;
        if (data == null) {
          return const _Shell(child: Center(child: Text('No hay plan activo.')));
        }
        final workout = widget.workoutId != null
            ? data.workoutById(widget.workoutId!)
            : data.today?.workout;
        if (workout == null) {
          return _Shell(
            child: _Error(
              message: widget.workoutId == null
                  ? 'Hoy no hay entrenamiento.'
                  : 'No encuentro ese workout en tu plan.',
            ),
          );
        }

        // Arranca sesión al primer frame si todavía no la creamos.
        if (_sessionId == null && _startError == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _ensureSession(workout);
          });
          return const _Shell(
            child: Center(child: CircularProgressIndicator(color: ArenaTokens.primary)),
          );
        }

        if (_startError != null) {
          return _Shell(child: _Error(message: _startError!));
        }

        final idx = widget.exerciseIndex.clamp(0, workout.exercises.length - 1);
        final exercise = workout.exercises[idx];

        // Inicializa valores locales viendo logs previos de esta sesión.
        final activeAsync = ref.watch(activeSessionProvider);
        _initLocalsIfNeeded(exercise, activeAsync.valueOrNull, idx);

        return _ActiveView(
          workout: workout,
          exercise: exercise,
          exerciseIndex: idx,
          currentSet: _currentSet,
          reps: _reps ?? 0,
          weight: _weight,
          busy: _loggingSet || _completing,
          onCompleteSet: () => _onCompleteSet(workout, idx, exercise),
        );
      },
    );
  }

  void _initLocalsIfNeeded(
    PlanExercise exercise,
    WorkoutSession? activeSession,
    int idx,
  ) {
    if (_reps != null) return; // ya inicializado
    // Logs guardados para este ejercicio en la sesión actual.
    final logs = (activeSession?.logs ?? const <ExerciseLog>[])
        .where((l) => l.exerciseIndex == idx)
        .toList();
    if (logs.isNotEmpty) {
      final lastSet = logs
          .map((l) => l.setNumber)
          .reduce((a, b) => a > b ? a : b);
      final last = logs.firstWhere((l) => l.setNumber == lastSet);
      _currentSet = (lastSet + 1).clamp(1, exercise.sets);
      _reps = last.reps;
      _weight = last.weightKg;
    } else {
      _currentSet = 1;
      _reps = _parseRepsHint(exercise.reps);
      // Peso sugerido por la IA. Si el plan es viejo y no tiene el campo,
      // se queda en 0 y el usuario lo ajusta (raro, regenerando se llena).
      _weight = exercise.suggestedWeightKg ?? 0;
    }
  }

  Future<void> _onCompleteSet(
    PlanWorkout workout,
    int idx,
    PlanExercise exercise,
  ) async {
    if (_sessionId == null) return;
    setState(() => _loggingSet = true);
    try {
      await ref.read(sessionRepositoryProvider).logSet(
            sessionId: _sessionId!,
            exerciseIndex: idx,
            exerciseName: exercise.name,
            muscleGroup: exercise.muscleGroup,
            setNumber: _currentSet,
            reps: _reps ?? 0,
            weightKg: _weight,
          );
    } on SessionRepositoryException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: ArenaTokens.danger),
        );
      }
      setState(() => _loggingSet = false);
      return;
    }

    ref.invalidate(activeSessionProvider);
    if (!mounted) return;

    // ¿Quedan series del ejercicio?
    if (_currentSet < exercise.sets) {
      final nextSet = _currentSet + 1;
      setState(() {
        _currentSet = nextSet;
        _loggingSet = false;
      });
      context.push(
        '/workout/rest?workoutId=${workout.id}&exerciseIndex=$idx&nextSet=$nextSet&restSeconds=${exercise.restSeconds}',
      );
      return;
    }
    // Último set del ejercicio. ¿Hay siguiente?
    if (idx + 1 < workout.exercises.length) {
      setState(() {
        _loggingSet = false;
        _reps = null; // re-init en el próximo build
        _currentSet = 1;
        _weight = 0;
      });
      context.go(
        '/workout/active?sessionId=$_sessionId&workoutId=${workout.id}&exerciseIndex=${idx + 1}',
      );
      return;
    }
    // Era el último set del último ejercicio → completar sesión.
    setState(() => _completing = true);
    try {
      await ref.read(sessionRepositoryProvider).complete(_sessionId!);
      ref.invalidate(activeSessionProvider);
      ref.invalidate(currentPlanWithTodayProvider);
      ref.invalidate(sessionStatsProvider);
      ref.invalidate(sessionHistoryProvider);
      if (!mounted) return;
      context.go('/workout/complete?sessionId=$_sessionId');
    } on SessionRepositoryException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: ArenaTokens.danger),
        );
        setState(() => _completing = false);
      }
    }
  }

  int _parseRepsHint(String reps) {
    final match = RegExp(r'\d+').firstMatch(reps);
    return match == null ? 0 : int.tryParse(match.group(0)!) ?? 0;
  }
}

class _ActiveView extends StatelessWidget {
  final PlanWorkout workout;
  final PlanExercise exercise;
  final int exerciseIndex;
  final int currentSet;
  final int reps;
  final double weight;
  final bool busy;
  final VoidCallback onCompleteSet;

  const _ActiveView({
    required this.workout,
    required this.exercise,
    required this.exerciseIndex,
    required this.currentSet,
    required this.reps,
    required this.weight,
    required this.busy,
    required this.onCompleteSet,
  });

  @override
  Widget build(BuildContext context) {
    final totalSets = exercise.sets;
    final isLastSet = currentSet >= totalSets;
    final isLastExercise = exerciseIndex >= workout.exercises.length - 1;
    final btnLabel = isLastSet
        ? (isLastExercise ? 'Terminar entrenamiento' : 'Siguiente ejercicio')
        : 'Completar serie';

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      // Si entramos por context.go() no hay stack. Volvemos a home.
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                          color: ArenaTokens.carbon, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const Icon(LucideIcons.x,
                          size: 18, color: ArenaTokens.surface),
                    ),
                  ),
                  Text('Serie $currentSet de $totalSets',
                      style: ArenaText.cardTitle(size: 14)),
                  Text(
                    '${exerciseIndex + 1}/${workout.exercises.length}',
                    style: ArenaText.subtitle().copyWith(fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < totalSets; i++) ...[
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: i < currentSet
                              ? ArenaTokens.primary
                              : ArenaTokens.inset,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    if (i < totalSets - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EJERCICIO ACTUAL', style: ArenaText.eyebrow()),
                  const SizedBox(height: 4),
                  Text(exercise.name,
                      style: ArenaText.h1().copyWith(fontSize: 28)),
                  const SizedBox(height: 4),
                  Text(
                    '${exercise.muscleGroup} · $totalSets series × ${exercise.reps}',
                    style: ArenaText.subtitle(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (exercise.techniqueNotes != null &&
                  exercise.techniqueNotes!.isNotEmpty)
                GestureDetector(
                  onTap: () => context.push(
                      '/workout/tecnica?workoutId=${workout.id}&exerciseIndex=$exerciseIndex'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: ArenaTokens.surface,
                      border: Border.all(color: ArenaTokens.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.playCircle,
                            size: 18, color: ArenaTokens.carbon),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            exercise.techniqueNotes!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ArenaText.subtitle().copyWith(fontSize: 12),
                          ),
                        ),
                        const Icon(LucideIcons.chevronRight,
                            size: 16, color: ArenaTokens.textFaint),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ArenaTokens.surface,
                  border: Border.all(color: ArenaTokens.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Esta serie',
                            style: ArenaText.cardTitle(size: 14)),
                        Text(
                          'Descanso: ${exercise.restSeconds}s',
                          style: ArenaText.subtitle().copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Valores FIJOS — el sistema decide, el usuario solo
                    // confirma que completó la serie.
                    Row(
                      children: [
                        Expanded(
                            child: _ReadOnlyBox(
                                label: 'Reps',
                                value: exercise.reps)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _ReadOnlyBox(
                                label: 'Peso (kg)',
                                value: weight > 0
                                    ? weight.toStringAsFixed(1)
                                    : '—')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      label: btnLabel,
                      loading: busy,
                      onPressed: busy ? null : onCompleteSet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => context.push(
                    '/workout/cambiar?workoutId=${workout.id}&exerciseIndex=$exerciseIndex'),
                child: Text('Cambiar este ejercicio',
                    style: ArenaText.cardTitle(
                        size: 14, color: ArenaTokens.carbon)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Caja de solo lectura con label arriba y valor en grande.
/// No tiene controles — el sistema decide el valor, el usuario solo confirma.
class _ReadOnlyBox extends StatelessWidget {
  final String label;
  final String value;
  const _ReadOnlyBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: ArenaTokens.inset,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label, style: ArenaText.eyebrow().copyWith(fontSize: 10)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: ArenaText.h1().copyWith(fontSize: 32, height: 1.0),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  final String message;
  const _Error({required this.message});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message,
            textAlign: TextAlign.center,
            style: ArenaText.subtitle(color: ArenaTokens.danger)),
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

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
