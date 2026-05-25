import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';

/// Llama `generatePlan` al backend y navega a Ready/Error según resultado.
/// Mientras espera, muestra mensajes rotativos cada 1.6s para que el wait
/// se sienta vivo (Gemini Flash típicamente responde en 5-12s).
class PlanLoadingScreen extends ConsumerStatefulWidget {
  const PlanLoadingScreen({super.key});

  @override
  ConsumerState<PlanLoadingScreen> createState() => _PlanLoadingScreenState();
}

class _PlanLoadingScreenState extends ConsumerState<PlanLoadingScreen> {
  static const _messages = [
    (title: 'Negociando con tus excusas', sub: 'Calculando tu nivel base...'),
    (title: 'Ajustando intensidad', sub: 'Tomando en cuenta tu rutina...'),
    (title: 'Mapeando tu objetivo', sub: 'Armando ejercicios y series...'),
    (title: 'Equilibrando calorías', sub: 'Cuadrando macros y comidas...'),
    (title: 'Casi listo', sub: 'Puliendo los detalles del plan...'),
  ];

  int _msgIndex = 0;
  Timer? _msgTimer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _msgTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
      if (!mounted) return;
      setState(() {
        _msgIndex = math.min(_msgIndex + 1, _messages.length - 1);
      });
    });

    // Disparamos la mutation en un microtask.
    Future.microtask(_runGeneration);
  }

  Future<void> _runGeneration() async {
    try {
      // Disparamos la mutation pero NO parseamos su respuesta — invalidamos
      // currentPlanProvider y dejamos que la pantalla Ready haga su propia
      // query a myPlan. Más resiliente a cambios de schema.
      await ref.read(planRepositoryProvider).generate();
      ref.invalidate(currentPlanProvider);

      // Verificamos via myPlan que efectivamente hay un plan ready.
      final fresh = await ref.read(planRepositoryProvider).fetchCurrent();
      if (!mounted || _finished) return;
      _finished = true;
      if (fresh != null && fresh.status == 'ready' && fresh.data != null) {
        context.go('/onboarding/ready');
      } else {
        debugPrint('[PlanLoading] generate() returned but myPlan empty/error: $fresh');
        context.go('/onboarding/error');
      }
    } catch (e, stack) {
      debugPrint('[PlanLoading] EXCEPTION: $e');
      debugPrint('[PlanLoading] STACK: $stack');
      if (!mounted || _finished) return;
      _finished = true;
      context.go('/onboarding/error');
    }
  }

  @override
  void dispose() {
    _msgTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = _messages[_msgIndex];
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 34),
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                border: Border.all(color: ArenaTokens.border),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14221C16),
                    blurRadius: 36,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _PlanLoadingRing(),
                  const SizedBox(height: 26),
                  // Altura fija para que el card no se redimensione cuando
                  // cambian los mensajes (peor caso: título 2 líneas + sub 2 líneas).
                  SizedBox(
                    height: 120,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: Column(
                        key: ValueKey(_msgIndex),
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            msg.title,
                            textAlign: TextAlign.center,
                            style: ArenaText.h1().copyWith(fontSize: 25, height: 1.08),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            msg.sub,
                            textAlign: TextAlign.center,
                            style: ArenaText.subtitle(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  _StatusPill(
                    activeIndex: math.min(_msgIndex, 2),
                    label: _msgIndex >= 4 ? 'Casi listo' : 'Procesando…',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanLoadingRing extends StatefulWidget {
  const _PlanLoadingRing();

  @override
  State<_PlanLoadingRing> createState() => _PlanLoadingRingState();
}

class _PlanLoadingRingState extends State<_PlanLoadingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 126,
      height: 126,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              size: const Size(126, 126),
              painter: _RingPainter(rotation: _ctrl.value),
            ),
          ),
          Positioned(
            left: 21,
            top: 21,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ArenaTokens.carbon.withValues(alpha: 0.9),
              ),
            ),
          ),
          Positioned(
            left: 28,
            top: 28,
            child: Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: ArenaTokens.carbon,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x331E1A16),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.zap, size: 34, color: ArenaTokens.surface),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double rotation;
  _RingPainter({required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 17.6;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final track = Paint()
      ..color = ArenaTokens.inset
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);

    final progress = Paint()
      ..color = ArenaTokens.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const sweep = 292 * math.pi / 180;
    final start = (rotation * 2 * math.pi) - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      progress,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.rotation != rotation;
}

class _StatusPill extends StatelessWidget {
  final int activeIndex;
  final String label;
  const _StatusPill({required this.activeIndex, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: ArenaTokens.inset,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == activeIndex ? ArenaTokens.primary : ArenaTokens.carbon,
              ),
            ),
            const SizedBox(width: 9),
          ],
          Text(
            label,
            style: ArenaText.eyebrow(color: ArenaTokens.textSec)
                .copyWith(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0),
          ),
        ],
      ),
    );
  }
}
