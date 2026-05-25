import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Pantalla de descanso entre series. Recibe:
/// - workoutId, exerciseIndex: para mostrar el "Sigue" real.
/// - nextSet: número de la próxima serie (1-indexed).
/// - restSeconds: duración del descanso.
class ExerciseRestScreen extends ConsumerStatefulWidget {
  final String? workoutId;
  final int exerciseIndex;
  final int nextSet;
  final int restSeconds;

  const ExerciseRestScreen({
    super.key,
    this.workoutId,
    this.exerciseIndex = 0,
    this.nextSet = 1,
    this.restSeconds = 90,
  });

  @override
  ConsumerState<ExerciseRestScreen> createState() => _ExerciseRestScreenState();
}

/// Frases rotativas. Dos bancos: el general aplica a cualquier rutina;
/// el de pierna se usa cuando el workout incluye ejercicios de tren inferior.
/// El banco se elige una vez al cargar la pantalla, según el muscleGroup/name
/// de los ejercicios del workout.
const _generalPhrases = <String>[
  'Tu playlist está lista. Tus excusas no.',
  'Hoy se entrena, aunque la motivación haya pedido vacaciones.',
  'No estás cansado, solo estás desbloqueando tu versión premium.',
  'Una repetición más. Sí, esa que siempre dices que ya no puedes.',
  'El gym no juzga… pero la caminadora sí.',
  'No venimos a sufrir… bueno, un poquito sí.',
  'Si puedes revisar redes 40 minutos, puedes entrenar 30.',
  'Tu meta no se va a alcanzar viendo memes de gym.',
  'Hoy no buscamos perfección, buscamos no rendirnos.',
  'Levantar el celular no cuenta como entrenamiento.',
  'Entrena como si tu yo del futuro estuviera mirando.',
  'El espejo no miente, pero tampoco hace el trabajo por ti.',
  'No es sudor, es tu versión anterior abandonando el cuerpo.',
  'Si el peso está liviano, sube. Si está pesado, respira.',
  'La disciplina entra cuando la motivación se hace la ocupada.',
  'Hoy se viene a entrenar, no solo a estrenar outfit.',
  'Tu cuerpo pidió sofá, pero tu meta pidió respeto.',
  'No te compares con nadie, compite con tu versión floja.',
  'Si ya llegaste al gym, ya venciste la primera excusa.',
  'El progreso no grita, pero se nota.',
  'Tu rutina no se va a hacer sola, aunque la mires con cariño.',
  'Entrenar cinco minutos es mejor que negociar una hora con la flojera.',
  'Hoy no hay excusas, solo repeticiones pendientes.',
  'Si duele el orgullo, probablemente faltó entrenar.',
  'La pesa no está pesada, solo está probando tu carácter.',
  'El descanso es importante, pero no lo uses como religión.',
  'No necesitas ganas, necesitas empezar.',
  'Hoy se suda por esa versión que quieres ver en el espejo.',
  'El gym te espera. Tus excusas también, pero ignóralas.',
  'Rutina de hoy: menos drama, más repeticiones.',
];

const _legDayPhrases = <String>[
  'Hoy toca pierna… que Dios nos agarre confesados.',
  'Día de pierna: el único día donde las gradas se vuelven enemigas.',
  'Hoy se entrena pierna. Mañana se camina como robot.',
  'Si sales caminando normal, algo hiciste mal.',
  'Pierna hoy, arrepentimiento mañana.',
  'Hoy las piernas lloran, pero el outfit del futuro agradece.',
  'Día de pierna: donde la valentía se mide en sentadillas.',
  'Las piernas no se saltan… aunque ellas quieran saltarse el día.',
  'Hoy toca pierna. Canceladas las gradas por 48 horas.',
  'No es dolor, es el tren inferior escribiendo una carta de queja.',
  'Entrenar pierna no es castigo, aunque se sienta como sentencia.',
  'Hoy no hay escape. Las sentadillas ya saben que viniste.',
  'Día de pierna: el cardio emocional del gym.',
  'Si tiemblas bajando las escaleras, vas por buen camino.',
  'Pierna no perdona, pero transforma.',
  'Hoy las piernas pagan la membresía completa.',
  'Sentadillas primero, arrepentimientos después.',
  'El verdadero enemigo no es la rutina, son las escaleras de mañana.',
  'Día de pierna: cuando sentarse también se vuelve una decisión seria.',
  'Hoy tus piernas van a descubrir nuevas formas de reclamar.',
  'Si la silla te da miedo después, entrenaste bien.',
  'Pierna hoy, caminata dramática mañana.',
  'No se salta pierna. Se llora, pero no se salta.',
  'Hoy toca pierna: activa modo supervivencia.',
  'Tus piernas pidieron descanso, pero tus glúteos pidieron progreso.',
  'Día de pierna: el único día donde el baño queda demasiado lejos.',
  'Si al terminar caminas raro, no te preocupes, es evolución.',
  'Hoy la rutina viene con temblor incluido.',
  'Pierna se entrena con fe, agua y mucha resignación.',
  'Después de pierna, cualquier silla parece una bendición.',
];

/// Detecta si el workout es día de pierna por keywords en muscleGroup/name.
/// Es categorización visual, no decisión de negocio — por eso vive en cliente.
bool _isLegDay(PlanWorkout w) {
  const keywords = <String>[
    'pierna', 'cuadr', 'cuádr', 'gluteo', 'glúteo', 'glute',
    'isquio', 'hamstring', 'pantorrilla', 'gemelo', 'calf',
    'tren inferior', 'sentadilla', 'squat', 'peso muerto', 'deadlift',
    'lunge', 'zancada', 'hip thrust', 'leg press', 'leg curl',
    'leg extension',
  ];
  return w.exercises.any((e) {
    final hay = '${e.muscleGroup} ${e.name}'.toLowerCase();
    return keywords.any(hay.contains);
  });
}

class _ExerciseRestScreenState extends ConsumerState<ExerciseRestScreen> {
  late int _secondsRemaining;
  late int _totalSeconds;
  Timer? _timer;

  /// Banco de frases activo. Por default general; se ajusta a "día de pierna"
  /// la primera vez que llega el workout (en build).
  List<String> _phraseBank = _generalPhrases;
  bool _bankResolved = false;

  late int _phraseIndex;
  Timer? _phraseTimer;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.restSeconds.clamp(15, 600);
    _secondsRemaining = _totalSeconds;

    _phraseIndex = math.Random().nextInt(_phraseBank.length);
    _phraseTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      setState(() {
        // Próxima frase distinta a la actual.
        int next;
        do {
          next = math.Random().nextInt(_phraseBank.length);
        } while (next == _phraseIndex && _phraseBank.length > 1);
        _phraseIndex = next;
      });
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsRemaining > 0) _secondsRemaining--;
      });
      // Cuando llega a 0, volvemos automáticamente a la sesión activa.
      if (_secondsRemaining == 0) {
        _timer?.cancel();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phraseTimer?.cancel();
    super.dispose();
  }

  String get _mmss {
    final m = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double get _progress {
    if (_totalSeconds <= 0) return 0;
    return ((_totalSeconds - _secondsRemaining) / _totalSeconds)
        .clamp(0.0, 1.0);
  }

  void _adjust(int deltaSeconds) {
    setState(() {
      _secondsRemaining = (_secondsRemaining + deltaSeconds).clamp(0, 999);
      _totalSeconds = math.max(_totalSeconds, _secondsRemaining);
    });
  }

  /// Decide el banco de frases la primera vez que llega el workout.
  void _resolveBank(PlanWorkout? workout) {
    if (_bankResolved || workout == null) return;
    _bankResolved = true;
    final newBank = _isLegDay(workout) ? _legDayPhrases : _generalPhrases;
    if (identical(newBank, _phraseBank)) return;
    setState(() {
      _phraseBank = newBank;
      _phraseIndex = math.Random().nextInt(_phraseBank.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final next = _resolveNext(planAsync.valueOrNull);
    // Resolver banco después del frame para evitar setState durante build.
    final workout = planAsync.valueOrNull?.data == null
        ? null
        : (widget.workoutId != null
            ? planAsync.valueOrNull!.data!.workoutById(widget.workoutId!)
            : planAsync.valueOrNull!.data!.today?.workout);
    if (workout != null && !_bankResolved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resolveBank(workout);
      });
    }

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          child: Column(
            children: [
              // Fila compacta: X a la izquierda + pill "Recuperando" centrada.
              // Sin título "Descanso" — el pill ya transmite el contexto.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                          color: ArenaTokens.carbon, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const Icon(LucideIcons.x,
                          size: 18, color: ArenaTokens.surface),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: ArenaTokens.primaryTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.coffee,
                            size: 16, color: ArenaTokens.primaryPress),
                        const SizedBox(width: 8),
                        Text('Recuperando',
                            style: ArenaText.cardTitle(
                                size: 13, color: ArenaTokens.primaryPress)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 16),
              // Frase rotativa con animación suave. Altura suficiente para 4 líneas.
              SizedBox(
                height: 110,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Padding(
                      key: ValueKey(_phraseIndex),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        _phraseBank[_phraseIndex],
                        textAlign: TextAlign.center,
                        style: ArenaText.h1().copyWith(
                          fontSize: 19,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              // Timer con anillo de progreso animado.
              SizedBox(
                width: 248,
                height: 248,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CustomPaint(
                        painter: _RingPainter(progress: _progress),
                      ),
                    ),
                    Container(
                      width: 200,
                      height: 200,
                      decoration: const BoxDecoration(
                        color: ArenaTokens.carbon,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _mmss,
                        style: ArenaText.h1(color: ArenaTokens.surface)
                            .copyWith(fontSize: 56, height: 1.0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _AdjustBtn(label: '+15s', onTap: () => _adjust(15)),
                  const SizedBox(width: 14),
                  _AdjustBtn(label: '-15s', onTap: () => _adjust(-15)),
                ],
              ),
              const Spacer(),
              if (next != null) _NextCard(next: next),
              const SizedBox(height: 14),
              AppButton(
                  label: 'Continuar ahora', onPressed: () => context.pop()),
            ],
          ),
        ),
      ),
    );
  }

  /// Calcula qué viene después del descanso basado en el plan.
  _NextItem? _resolveNext(Plan? plan) {
    if (plan?.data == null) return null;
    final workout = widget.workoutId != null
        ? plan!.data!.workoutById(widget.workoutId!)
        : plan!.data!.today?.workout;
    if (workout == null || workout.exercises.isEmpty) return null;
    final idx = widget.exerciseIndex.clamp(0, workout.exercises.length - 1);
    final exercise = workout.exercises[idx];
    return _NextItem(
      exerciseName: exercise.name,
      muscleGroup: exercise.muscleGroup,
      reps: exercise.reps,
      suggestedWeightKg: exercise.suggestedWeightKg,
      setNumber: widget.nextSet,
      totalSets: exercise.sets,
    );
  }
}

class _NextItem {
  final String exerciseName;
  final String muscleGroup;
  final String reps;
  final double? suggestedWeightKg;
  final int setNumber;
  final int totalSets;

  const _NextItem({
    required this.exerciseName,
    required this.muscleGroup,
    required this.reps,
    required this.suggestedWeightKg,
    required this.setNumber,
    required this.totalSets,
  });
}

class _NextCard extends StatelessWidget {
  final _NextItem next;
  const _NextCard({required this.next});

  @override
  Widget build(BuildContext context) {
    final weight = next.suggestedWeightKg;
    final weightLabel = (weight != null && weight > 0)
        ? '${weight.toStringAsFixed(1)} kg'
        : 'Sin peso';
    return Container(
      padding: const EdgeInsets.all(18),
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
              Text('SIGUE', style: ArenaText.eyebrow()),
              Text('Serie ${next.setNumber} de ${next.totalSets}',
                  style: ArenaText.subtitle().copyWith(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: ArenaTokens.inset,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.dumbbell,
                    size: 22, color: ArenaTokens.carbon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(next.exerciseName,
                        style: ArenaText.cardTitle(size: 16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('${next.reps} reps · $weightLabel',
                        style: ArenaText.subtitle().copyWith(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pinta un anillo de progreso: track gris + arco naranja desde top (-π/2)
/// según el porcentaje cumplido.
class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final track = Paint()
      ..color = ArenaTokens.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    if (progress > 0) {
      final arc = Paint()
        ..color = ArenaTokens.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

class _AdjustBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AdjustBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          border: Border.all(color: ArenaTokens.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label, style: ArenaText.cardTitle(size: 14)),
      ),
    );
  }
}
