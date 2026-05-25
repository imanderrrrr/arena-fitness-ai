import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../providers/coach_providers.dart';
import '../../providers/plan_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/rest_providers.dart';
import '../../providers/session_providers.dart';
import '../../providers/technique_providers.dart';
import '../../theme.dart';
import '../../widgets/home_header.dart';

class InicioTab extends ConsumerWidget {
  const InicioTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final name = (profile?.nickname?.isNotEmpty == true
        ? profile!.nickname!
        : (profile?.fullName?.split(' ').first ?? ''));

    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final today = planAsync.valueOrNull?.data?.today;
    final isRestDay = today?.isRestDay == true || today?.workout == null;
    // Tip diario generado por LLM, cacheado server-side por (user, día).
    // Mientras carga o si falla, fallback al fragmento rotativo del plan.
    final dailyTipAsync = ref.watch(dailyCoachTipProvider);
    final coachMessage = dailyTipAsync.valueOrNull ??
        planAsync.valueOrNull?.data?.coach.currentTip();
    final stats = ref.watch(sessionStatsProvider).valueOrNull;

    // Día actual en formato YYYY-MM-DD para chequear si fue confirmado.
    // El set viene del backend (FutureProvider) → persiste entre sesiones.
    // Mientras está loading mostramos el estado "pendiente" por default.
    final todayKey = formatClientDate(DateTime.now());
    final confirmedSet =
        ref.watch(restConfirmedDatesProvider).valueOrNull ?? const <String>{};
    final restConfirmed = isRestDay && confirmedSet.contains(todayKey);

    // Pre-warm de técnica de los ejercicios de HOY (y del próximo workout)
    // en background. Si el cache server-side ya los tiene, es instantáneo.
    // Si no, Gemini los genera mientras el usuario mira el resto de la UI.
    // Esto NO decide qué ejercicios — sólo transporta lo que el backend ya
    // definió en today/upcoming.
    final todayWorkout = planAsync.valueOrNull?.data?.today?.workout;
    if (todayWorkout != null) {
      prefetchWorkoutTechniques(ref, todayWorkout);
    }
    final upcoming = planAsync.valueOrNull?.data?.upcoming;
    if (upcoming != null && upcoming.isNotEmpty) {
      prefetchWorkoutTechniques(ref, upcoming.first.workout);
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(currentPlanWithTodayProvider);
        ref.invalidate(sessionStatsProvider);
      },
      color: ArenaTokens.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          HomeHeader(
            greeting: 'Buen día',
            name: name,
            streak: stats?.streak ?? 0,
            avatarInitial: name.isNotEmpty ? name[0].toUpperCase() : 'A',
          ),
          // En días de descanso: banner de coach específico. Si ya fue
          // confirmado por el usuario, cambia a la variante verde "Listo"
          // — la transición la maneja AnimatedSwitcher con cross-fade.
          if (isRestDay && today != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeInOutCubic,
                switchOutCurve: Curves.easeInOutCubic,
                transitionBuilder: _fadeScaleTransition,
                child: restConfirmed
                    ? const _RestDayConfirmedCoachBand(
                        key: ValueKey('coach-confirmed'),
                      )
                    : const _RestDayCoachBand(
                        key: ValueKey('coach-pending'),
                      ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _CoachChatBand(message: coachMessage),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: planAsync.when(
              loading: () => const _HeroSkeleton(),
              error: (e, _) => _HeroError(message: e.toString()),
              data: (plan) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeInOutCubic,
                switchOutCurve: Curves.easeInOutCubic,
                transitionBuilder: _fadeScaleTransition,
                // Layout custom: el outgoing widget queda detrás del incoming
                // sin "saltar" — ambos centrados verticalmente al top.
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: <Widget>[
                    ...previous,
                    if (current != null) current,
                  ],
                ),
                child: _HeroFromPlan(
                  // La key debe cambiar cuando restConfirmed cambia, para que
                  // AnimatedSwitcher entienda que es un widget "nuevo".
                  key: ValueKey('hero-${restConfirmed ? 'confirmed' : 'pending'}'),
                  plan: plan,
                  restConfirmed: restConfirmed,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: _WeekProgressCard(plan: planAsync.valueOrNull),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: _InviteBanner(),
          ),
        ],
      ),
    );
  }
}

/// Coach IA chat band (frame `DDSKl` del Pencil). Card peach con:
///   - Circle naranja con ícono de chat
///   - Título "Coach IA abre chat contextual" + body con la pregunta de hoy
///   - Pill negra "Abrir chat ↗" que abre el chat (placeholder snackbar
///     hasta que se implemente la pantalla de chat).
///
/// Si `message` viene del tip diario del coach (LLM), se usa como cuerpo
/// para personalizar la sugerencia; si no, fallback a la pregunta default
/// del diseño.
class _CoachChatBand extends StatelessWidget {
  final String? message;
  const _CoachChatBand({this.message});

  @override
  Widget build(BuildContext context) {
    final body = message != null && message!.isNotEmpty
        ? message!
        : 'Pregunta: "¿bajo peso o voy por liga?"';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4E0D2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8D0BE), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Chat signal circle
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: ArenaTokens.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              LucideIcons.messageSquare,
              size: 16,
              color: ArenaTokens.surface,
            ),
          ),
          const SizedBox(width: 9),
          // Title + body
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coach IA abre chat contextual',
                  style: ArenaText.cardTitle(size: 13)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 11, height: 1.15),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          // Open chat CTA → navega al Coach IA Chat Screen
          GestureDetector(
            onTap: () => context.push('/coach/chat'),
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: ArenaTokens.carbon,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Abrir chat',
                    style: ArenaText.button().copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    LucideIcons.arrowUpRight,
                    size: 14,
                    color: ArenaTokens.surface,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/liga/invitar'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ArenaTokens.primaryTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: ArenaTokens.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.users,
                    size: 22, color: ArenaTokens.primaryPress),
              ),
            ),
            const SizedBox(height: 10),
            Text('Aún no tienes rivales',
                textAlign: TextAlign.center,
                style: ArenaText.cardTitle(size: 16)),
            const SizedBox(height: 6),
            Text(
              'Compite con tus amigos y peleen por el primer puesto de la liga.',
              textAlign: TextAlign.center,
              style: ArenaText.subtitle(color: ArenaTokens.ink)
                  .copyWith(fontSize: 13),
            ),
            const SizedBox(height: 14),
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ArenaTokens.carbon, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text('Invitar amigos', style: ArenaText.cardTitle(size: 15)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroFromPlan extends StatelessWidget {
  final Plan? plan;
  final bool restConfirmed;
  const _HeroFromPlan({
    super.key,
    required this.plan,
    this.restConfirmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final today = plan?.data?.today;
    if (today == null) return const _HeroEmpty();
    if (today.isRestDay || today.workout == null) {
      if (restConfirmed) {
        return _HeroRestDayConfirmed(day: today.day);
      }
      return _HeroRestDay(day: today.day, notes: today.notes);
    }
    // "Día N de M" = posición del día actual dentro de los días de entreno
    // de la semana. Ej: si entrenás Lun/Mar/Mie/Vie/Sab y hoy es miércoles,
    // mostramos "Día 3 de 5".
    final week = plan?.data?.weekStatus ?? const <WeekDayStatus>[];
    final trainingDays = week.where((d) => !d.isRestDay).toList();
    final total = trainingDays.length;
    final todayIdx = trainingDays.indexWhere((d) => d.isToday);
    final dayLabel = (todayIdx >= 0 && total > 0)
        ? 'Día ${todayIdx + 1} de $total'
        : null;
    return _HeroRoutineCard(
      today: today,
      workout: today.workout!,
      dayLabel: dayLabel,
    );
  }
}

class _HeroRoutineCard extends StatelessWidget {
  final TodaySnapshot today;
  final PlanWorkout workout;
  final String? dayLabel;
  const _HeroRoutineCard({
    required this.today,
    required this.workout,
    this.dayLabel,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/workout/ver-cambiar?workoutId=${workout.id}'),
      child: ArenaCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'HOY · ${today.day.toUpperCase()}',
                  style: ArenaText.eyebrow().copyWith(
                      fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700),
                ),
                Text(
                  dayLabel ?? workout.focus,
                  style:
                      ArenaText.subtitle(color: ArenaTokens.textFaint).copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(workout.name,
                style: ArenaText.h1().copyWith(fontSize: 23, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Row(
              children: [
                _MetaChip(
                    icon: LucideIcons.dumbbell,
                    label: '${workout.exercises.length} ejercicios'),
                const SizedBox(width: 14),
                _MetaChip(icon: LucideIcons.timer, label: '${workout.durationMin} min'),
              ],
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () =>
                  context.push('/workout/active?workoutId=${workout.id}&exerciseIndex=0'),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: ArenaTokens.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text('Empezar entrenamiento',
                    style: ArenaText.button().copyWith(fontSize: 15)),
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => context.push('/workout/ver-cambiar?workoutId=${workout.id}'),
              child: Center(
                child: Text('Ver o cambiar ejercicios',
                    style: ArenaText.cardTitle(size: 12, color: ArenaTokens.primaryPress)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Día de descanso ──────────────────────────────────────────
//
// Diseño espejo del frame `qGlhR` "Inicio - Día libre / descanso" del .pen.
// Estructura:
//   - topRow: "HOY · DÍA" ↔ "Pausa"
//   - Título: "Día libre"
//   - Subtítulo: notes del plan o copy default
//   - metaRow: "🍃 Recuperación activa" / "⏱ Sin carga alta"
//   - sub-card "Plan suave de hoy" con 3 items (Movilidad / Caminata / Dormir)
//   - botón "Confirmar descanso" (no-op por ahora)
//   - link "Ver plan de mañana"
class _HeroRestDay extends ConsumerWidget {
  final String day;
  final String? notes;
  const _HeroRestDay({required this.day, this.notes});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Texto descriptivo fijo según el diseño Pencil. Si el plan trae `notes`
    // del día, los agregamos como segundo párrafo (no los pisamos).
    const description =
        'Hoy se recupera para volver mejor. Bajamos la carga, pero no salimos del plan. Descansar también suma.';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD9C9AD), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F221C16),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // topRow
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HOY · ${day.toUpperCase()}',
                style: ArenaText.eyebrow().copyWith(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Pausa',
                style: ArenaText.subtitle(color: ArenaTokens.textFaint)
                    .copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Título
          Text(
            'Día libre',
            style: ArenaText.h1().copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          // Subtítulo (siempre presente)
          Text(
            description,
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (notes != null && notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              notes!,
              style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          // metaRow
          Row(
            children: const [
              _RestMetaChip(icon: LucideIcons.leaf, label: 'Recuperación activa'),
              SizedBox(width: 14),
              _RestMetaChip(icon: LucideIcons.timer, label: 'Sin carga alta'),
            ],
          ),
          const SizedBox(height: 16),
          // Plan suave de hoy
          const _SoftPlanCard(),
          const SizedBox(height: 16),
          // Botón confirmar descanso → llama la mutation confirmRestDay
          // en el backend. El restConfirmedDatesProvider se invalida y
          // refresca, lo que dispara el rebuild a "_HeroRestDayConfirmed".
          GestureDetector(
            onTap: () {
              final todayKey = formatClientDate(DateTime.now());
              final notifier = ref.read(
                restConfirmationNotifierProvider(todayKey).notifier,
              );
              // Fire-and-forget — la UI ya va a refrescar cuando el
              // provider del set se invalide.
              notifier.confirm();
            },
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: ArenaTokens.primary,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40E0561F),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                'Confirmar descanso',
                style: ArenaText.button().copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Link "Ver plan de mañana"
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Ver plan de mañana',
                style: ArenaText.cardTitle(
                  size: 12,
                  color: const Color(0xFFA6753A),
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner amber claro que se muestra arriba del hero solo en días de descanso.
class _RestDayCoachBand extends StatelessWidget {
  const _RestDayCoachBand({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5DDCF), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            LucideIcons.leaf,
            size: 17,
            color: Color(0xFFA6753A),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tu semana viene pesada. Hoy toca recuperar sin culpa.',
              style: ArenaText.cardTitle(size: 13).copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner verde post-confirmación (frame MLWMe del diseño "Descanso confirmado").
class _RestDayConfirmedCoachBand extends StatelessWidget {
  const _RestDayConfirmedCoachBand({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EFEA), // verde claro
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC7DDCF), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            LucideIcons.checkCircle,
            size: 17,
            color: ArenaTokens.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Listo. Tu día libre quedó guardado.',
              style: ArenaText.cardTitle(size: 13).copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card hero del estado "Descanso confirmado" (frame kbgRx del Pencil).
/// Reemplaza a `_HeroRestDay` después de tocar "Confirmar descanso".
///
/// Diferencias visuales con la versión pre-confirmación:
///   - Fondo del card más claro (#FBF9F5 en vez del cream #EFE3CC)
///   - Border verde tenue (#C7DDCF)
///   - Chip verde "descanso registrado" arriba
///   - Sub-card "Hoy queda así" (en vez de "Plan suave de hoy"), con
///     primer item siendo "Día libre / Guardado en tu plan" con check verde
///   - Botón principal pasa a "Ver plan de mañana"
///   - Link cambia a "Mover entreno a mañana"
class _HeroRestDayConfirmed extends StatelessWidget {
  final String day;
  const _HeroRestDayConfirmed({required this.day});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC7DDCF), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F221C16),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // topRow
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HOY · ${day.toUpperCase()}',
                style: ArenaText.eyebrow().copyWith(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Descanso',
                style: ArenaText.subtitle(color: ArenaTokens.textFaint)
                    .copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Chip verde "descanso registrado"
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFE7EFEA),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFC7DDCF), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check,
                    size: 13,
                    color: ArenaTokens.success,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'DESCANSO REGISTRADO',
                    style: ArenaText.eyebrow(color: ArenaTokens.success)
                        .copyWith(
                      fontSize: 10,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Título
          Text(
            'Descanso confirmado',
            style: ArenaText.h1().copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          // Descripción
          Text(
            'Hoy tu plan queda en modo recuperación. Ya registramos tu día libre. Descansar también es parte del progreso.',
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          // Sub-card "Hoy queda así"
          const _TodayRestedCard(),
          const SizedBox(height: 16),
          // Botón "Ver plan de mañana" → resuelve el siguiente workout no-rest
          // a partir del weekly_schedule del plan y navega a su detalle.
          Consumer(
            builder: (context, ref, _) {
              return GestureDetector(
                onTap: () => _verPlanDeManana(context, ref),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: ArenaTokens.primary,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40E0561F),
                        blurRadius: 22,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Ver plan de mañana',
                    style: ArenaText.button().copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          // Link "Mover entreno a mañana"
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Mover entreno a mañana',
                style: ArenaText.cardTitle(
                  size: 12,
                  color: const Color(0xFFA6753A),
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sub-card "Hoy queda así" — versión post-confirmación del soft plan.
/// Primer item es el "día libre" ya guardado, los otros dos son las
/// actividades suaves opcionales.
class _TodayRestedCard extends StatelessWidget {
  const _TodayRestedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECE3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5DDCF), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'HOY QUEDA ASÍ',
            style: ArenaText.eyebrow(color: ArenaTokens.success).copyWith(
              fontSize: 11,
              letterSpacing: 0.4,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          const _RestedPlanItem(
            icon: Icons.check,
            iconColor: ArenaTokens.success,
            iconBg: Color(0xFFE7EFEA),
            title: 'Día libre',
            subtitle: 'Guardado en tu plan',
          ),
          const SizedBox(height: 10),
          const _RestedPlanItem(
            icon: LucideIcons.leaf,
            iconColor: Color(0xFFA6753A),
            iconBg: Color(0xFFEFE3CC),
            title: 'Movilidad suave opcional',
            subtitle: 'Solo si te hace bien',
          ),
          const SizedBox(height: 10),
          const _RestedPlanItem(
            icon: LucideIcons.shield,
            iconColor: ArenaTokens.info,
            iconBg: Color(0xFFE6EFF1),
            title: 'Sin carga alta',
            subtitle: 'No hace falta apretar hoy',
          ),
        ],
      ),
    );
  }
}

class _RestedPlanItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  const _RestedPlanItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ArenaText.cardTitle(size: 14).copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _RestMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: ArenaTokens.textSec),
        const SizedBox(width: 6),
        Text(
          label,
          style: ArenaText.cardTitle(size: 13, color: ArenaTokens.textSec)
              .copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _SoftPlanCard extends StatelessWidget {
  const _SoftPlanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5DDCF), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PLAN SUAVE DE HOY',
            style: ArenaText.eyebrow(color: const Color(0xFFA6753A)).copyWith(
              fontSize: 11,
              letterSpacing: 0.4,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          const _SoftPlanItem(
            icon: LucideIcons.stretchHorizontal,
            iconColor: Color(0xFFE0561F),
            iconBg: Color(0xFFF4E0D2),
            title: 'Movilidad',
            subtitle: '10–15 min',
          ),
          const SizedBox(height: 10),
          const _SoftPlanItem(
            icon: LucideIcons.footprints,
            iconColor: Color(0xFFA6753A),
            iconBg: Color(0xFFEFE3CC),
            title: 'Caminata opcional',
            subtitle: 'Solo si te hace bien',
          ),
          const SizedBox(height: 10),
          const _SoftPlanItem(
            icon: LucideIcons.moon,
            iconColor: Color(0xFF3C8C5A),
            iconBg: Color(0xFFE7EFEA),
            title: 'Dormir mejor',
            subtitle: 'Prioridad de hoy',
          ),
        ],
      ),
    );
  }
}

class _SoftPlanItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  const _SoftPlanItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECE3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ArenaText.cardTitle(size: 14).copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroEmpty extends StatelessWidget {
  const _HeroEmpty();
  @override
  Widget build(BuildContext context) {
    return ArenaCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tu plan no está listo',
              style: ArenaText.h1().copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(
            'Generá tu plan ahora y arrancamos.',
            style: ArenaText.subtitle().copyWith(fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.go('/onboarding/loading'),
            style: FilledButton.styleFrom(
              backgroundColor: ArenaTokens.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Generar plan ahora',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();
  @override
  Widget build(BuildContext context) {
    return ArenaCard(
      padding: const EdgeInsets.all(16),
      child: const SizedBox(
        height: 180,
        child: Center(
          child: CircularProgressIndicator(color: ArenaTokens.primary),
        ),
      ),
    );
  }
}

class _HeroError extends StatelessWidget {
  final String message;
  const _HeroError({required this.message});
  @override
  Widget build(BuildContext context) {
    return ArenaCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No pude cargar tu plan',
              style: ArenaText.cardTitle(size: 14, color: ArenaTokens.danger)),
          const SizedBox(height: 6),
          Text(message, style: ArenaText.subtitle().copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: ArenaTokens.textSec),
        const SizedBox(width: 6),
        Text(label, style: ArenaText.subtitle().copyWith(fontSize: 13)),
      ],
    );
  }
}

/// Resumen "Tu semana" — clickeable, lleva a `/workout/progreso`.
/// Cada día tiene un círculo visible: verde (completado), naranja (hoy),
/// outline (futuro o descanso), o gris con X tachada (workout perdido).
/// Card "Tu semana" del Inicio (frame `S5IKl` del Pencil). Muestra:
///   - "Tu semana" header
///   - Puntos del usuario (gigante) + delta "+X hoy" si entrenó hoy
///   - Meta semanal + "N de M entrenos" + progress bar naranja
///
/// Puntos derivados: 85 por sesión completada esta semana. "+25 hoy" si
/// hoy ya hay sesión completada. Es una métrica de gamificación simple;
/// cuando agreguemos un sistema formal de puntos se cambia acá nomás.
class _WeekProgressCard extends StatelessWidget {
  final Plan? plan;
  const _WeekProgressCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final week = plan?.data?.weekStatus ?? const <WeekDayStatus>[];
    final trainingDays = week.where((d) => !d.isRestDay).toList();
    final total = trainingDays.length;
    final completed = trainingDays.where((d) => d.isCompleted).length;
    final pct = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    const pointsPerSession = 85;
    const pointsForToday = 25;
    final points = completed * pointsPerSession;
    final didToday =
        trainingDays.any((d) => d.isToday && d.isCompleted);

    return GestureDetector(
      onTap: () => context.push('/workout/progreso'),
      child: ArenaCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tu semana',
              style: ArenaText.cardTitle(size: 14)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            // Puntos + delta verde
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$points',
                  style: ArenaText.h1().copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'puntos',
                    style: ArenaText.subtitle(color: ArenaTokens.textSec)
                        .copyWith(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
                const Spacer(),
                if (didToday)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '+$pointsForToday hoy',
                      style: ArenaText.cardTitle(
                        size: 12,
                        color: ArenaTokens.success,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            // Meta semanal + N de M
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Meta semanal',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 12),
                ),
                Text(
                  '$completed de $total entrenos',
                  style: ArenaText.cardTitle(size: 12)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: const Color(0xFFEDE7DB),
                valueColor: const AlwaysStoppedAnimation(ArenaTokens.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// _WeekDayBubble fue removido al rediseñar _WeekProgressCard según el
// diseño Pencil (frame S5IKl), que no muestra los círculos por día.

/// Días de la semana en español, lunes-primero. Mismo orden que `weekday`
/// de DateTime menos uno (DateTime.weekday: 1=Lun ... 7=Dom).
const _diasEsLunesPrimero = [
  'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'
];

/// Resuelve el workout de mañana según el weekly_schedule del plan activo y
/// navega a su pantalla de detalle. Si mañana es rest day (o no hay plan),
/// muestra un toast contextual.
void _verPlanDeManana(BuildContext context, WidgetRef ref) {
  // Usamos el provider "with today" porque es el que ya está vivo en el
  // árbol de _HeroRestDayConfirmed. currentPlanProvider sin watcher activo
  // devuelve valueOrNull == null aunque haya plan guardado.
  final planAsync = ref.read(currentPlanWithTodayProvider);
  final data = planAsync.valueOrNull?.data;
  if (data == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Todavía no tenés un plan activo.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  final manana = DateTime.now().add(const Duration(days: 1));
  final diaManana = _diasEsLunesPrimero[manana.weekday - 1];

  final entry = data.weeklySchedule.firstWhere(
    (d) => d.day == diaManana,
    orElse: () => const PlanDay(day: '', restDay: true),
  );

  if (entry.restDay || entry.workoutId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mañana ($diaManana) también es día de descanso.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  context.push('/workout/detalle-futura?workoutId=${entry.workoutId}');
}

/// Transición usada por los AnimatedSwitcher de descanso: cross-fade + un
/// sutil scale (0.96 → 1.0) para que el cambio se sienta vivo, no abrupto,
/// pero sin llamar demasiado la atención.
Widget _fadeScaleTransition(Widget child, Animation<double> animation) {
  return FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.96, end: 1.0).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeInOutCubic),
      ),
      child: child,
    ),
  );
}
