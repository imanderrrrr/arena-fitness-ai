import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../data/session/session.dart' show SessionStats;
import '../../providers/coach_providers.dart';
import '../../providers/plan_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';

/// Tab "Rutina" — implementa el frame `e2CByg` "Rutina Screen" del Pencil.
///
/// Composición:
///   1. Header: título + subtítulo "Tu entrenamiento · día" + botón calendario.
///   2. Hero workout card con label pill, título, meta chips y CTA.
///   3. Coach card (cream rosado) con badge "COACH" y mensaje.
///   4. Card "Esta semana" con stats, barra de progreso y chip "Ver progreso".
///   5. Próximos entrenamientos: cards con sello de fecha.
///   6. Accesos rápidos: Biblioteca, Historial, Ajustar.
///   7. Banner oscuro "DEL COACH" con mensaje motivacional.
class RutinaTab extends ConsumerWidget {
  const RutinaTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final stats = ref.watch(sessionStatsProvider).valueOrNull;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final plan = planAsync.valueOrNull;
    final today = plan?.data?.today;
    final coach = plan?.data?.coach;
    final isRestDay = today?.isRestDay == true || today?.workout == null;
    final nickname = profile?.nickname?.isNotEmpty == true
        ? profile!.nickname!
        : (profile?.fullName?.split(' ').first ?? '');

    // Tip diario del coach generado por LLM, cacheado server-side por día.
    // Si todavía no llegó (loading) o falló, hacemos fallback al fragmento
    // rotativo del coach.openingMessage.
    final dailyTipAsync = ref.watch(dailyCoachTipProvider);
    final coachMessage = dailyTipAsync.valueOrNull ??
        coach?.currentTip() ??
        '';

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(currentPlanWithTodayProvider);
        ref.invalidate(sessionStatsProvider);
      },
      color: ArenaTokens.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: isRestDay
            ? _buildRestDayLayout(
                today: today,
                coachMessage: coachMessage,
                plan: plan,
                stats: stats,
                nickname: nickname,
              )
            : _buildWorkoutDayLayout(
                planAsync: planAsync,
                today: today,
                coachMessage: coachMessage,
                plan: plan,
                stats: stats,
              ),
      ),
    );
  }

  // ─── Layout día de entreno (frame e2CByg) ────────────────────────
  List<Widget> _buildWorkoutDayLayout({
    required AsyncValue<Plan?> planAsync,
    required TodaySnapshot? today,
    required String coachMessage,
    required Plan? plan,
    required SessionStats? stats,
  }) {
    return [
      _RutinaHeader(dayLabel: today?.day),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: planAsync.when(
          loading: () => const _HeroLoading(),
          error: (e, _) => _HeroError(message: e.toString()),
          data: (_) => _HeroCard(today: today),
        ),
      ),
      if (coachMessage.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: _CoachCard(
            message: coachMessage,
            badgeColor: ArenaTokens.primary,
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: _EstaSemanaCard(plan: plan, stats: stats),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: _ProximosSection(plan: plan),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: _AccesosSection(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: _MotivCard(
          message:
              'Tu plan no busca matarte en una semana. Busca que volvás mañana.',
        ),
      ),
    ];
  }

  // ─── Layout día de descanso (frame vmdvN) ────────────────────────
  List<Widget> _buildRestDayLayout({
    required TodaySnapshot? today,
    required String coachMessage,
    required Plan? plan,
    required SessionStats? stats,
    required String nickname,
  }) {
    return [
      _RutinaHeaderRest(nickname: nickname),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: _HeroRestCard(today: today),
      ),
      if (coachMessage.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: _CoachCard(
            message: coachMessage,
            badgeColor: const Color(0xFF1E1A16),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: _WeekRestCard(plan: plan, stats: stats),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        child: _ProximosSection(
          plan: plan,
          subtitle: 'Continuidad después del descanso',
          highlightFirst: true,
        ),
      ),
    ];
  }
}

// ─── Header ──────────────────────────────────────────────

class _RutinaHeader extends StatelessWidget {
  final String? dayLabel;
  const _RutinaHeader({this.dayLabel});

  @override
  Widget build(BuildContext context) {
    final day = (dayLabel ?? '').toLowerCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rutina',
                  style: ArenaText.h1().copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  day.isEmpty
                      ? 'Tu entrenamiento de hoy'
                      : 'Tu entrenamiento · $day',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/workout/calendario'),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.calendarDays,
                size: 18,
                color: ArenaTokens.carbon,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hero card del día ───────────────────────────────────

class _HeroCard extends StatelessWidget {
  final TodaySnapshot? today;
  const _HeroCard({this.today});

  @override
  Widget build(BuildContext context) {
    final t = today;
    if (t == null) return const _HeroEmpty();
    final workout = t.workout;
    if (t.isRestDay || workout == null) {
      return const _HeroRest();
    }

    final dayLabel = 'HOY · ${t.day.toUpperCase()}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F221C16),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Label pill
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ArenaTokens.primaryTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                dayLabel,
                style: ArenaText.eyebrow(color: const Color(0xFF6B4A1F))
                    .copyWith(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Title + subtitle
          Text(
            workout.name,
            style: ArenaText.h1().copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            workout.focus,
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          // Meta row
          Row(
            children: [
              _HeroMetaChip(
                icon: LucideIcons.dumbbell,
                label: '${workout.exercises.length} ejercicios',
              ),
              const SizedBox(width: 14),
              _HeroMetaChip(
                icon: LucideIcons.clock,
                label: '${workout.durationMin} min',
              ),
              const SizedBox(width: 14),
              const _HeroMetaChip(
                icon: LucideIcons.activity,
                label: 'Intensidad media',
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Primary CTA
          GestureDetector(
            onTap: () => context.push(
              '/workout/active?workoutId=${workout.id}&exerciseIndex=0',
            ),
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: ArenaTokens.primary,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x5CE0561F),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.play, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Empezar entrenamiento',
                    style: ArenaText.button().copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Link
          GestureDetector(
            onTap: () =>
                context.push('/workout/ver-cambiar?workoutId=${workout.id}'),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ver o cambiar ejercicios',
                    style: ArenaText.cardTitle(size: 13).copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: ArenaTokens.ink,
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

class _HeroMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _HeroMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: ArenaTokens.ink),
        const SizedBox(width: 6),
        Text(
          label,
          style: ArenaText.cardTitle(size: 12).copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HeroEmpty extends StatelessWidget {
  const _HeroEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tu plan no está listo',
              style: ArenaText.h1().copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(
            'Generá tu plan desde el onboarding para ver el entreno de hoy.',
            style: ArenaText.subtitle().copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _HeroRest extends StatelessWidget {
  const _HeroRest();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Día libre',
              style: ArenaText.h1().copyWith(
                  fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            'Hoy no hay entrenamiento. Aprovechá para recuperar.',
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroLoading extends StatelessWidget {
  const _HeroLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: const SizedBox(
        height: 200,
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No pude cargar tu rutina',
            style: ArenaText.cardTitle(size: 14, color: ArenaTokens.danger),
          ),
          const SizedBox(height: 6),
          Text(message, style: ArenaText.subtitle().copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

// ─── Coach card (cream con badge "COACH") ────────────────

class _CoachCard extends StatelessWidget {
  final String message;
  final Color badgeColor;
  const _CoachCard({required this.message, required this.badgeColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4E0D2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pill "COACH"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'COACH',
              style: ArenaText.eyebrow(color: Colors.white).copyWith(
                fontSize: 10,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: ArenaText.cardTitle(size: 14).copyWith(
              fontWeight: FontWeight.w700,
              height: 1.38,
              color: const Color(0xFF1E1A16),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header día de descanso ──────────────────────────────────────

class _RutinaHeaderRest extends StatelessWidget {
  final String nickname;
  const _RutinaHeaderRest({required this.nickname});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nickname.isNotEmpty ? nickname : 'Tu rutina',
                  style: ArenaText.h1().copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tu rutina',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/workout/calendario'),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.calendarDays,
                size: 18,
                color: ArenaTokens.carbon,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hero card "Día libre" ───────────────────────────────────────

class _HeroRestCard extends StatelessWidget {
  final TodaySnapshot? today;
  const _HeroRestCard({required this.today});

  @override
  Widget build(BuildContext context) {
    final dayLabel = today != null
        ? 'HOY · ${today!.day.toUpperCase()}'
        : 'HOY · DESCANSO';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD9C9AD), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F221C16),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pill HOY · DÍA
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ArenaTokens.primaryTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                dayLabel,
                style: ArenaText.eyebrow(color: const Color(0xFF6B4A1F))
                    .copyWith(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          // Badge verde "Recuperación"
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
                    LucideIcons.leaf,
                    size: 13,
                    color: ArenaTokens.success,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Recuperación',
                    style: ArenaText.eyebrow(color: ArenaTokens.success)
                        .copyWith(
                      fontSize: 10,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          // Título "Día libre"
          Text(
            'Día libre',
            style: ArenaText.h1().copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            today?.notes ??
                'Hoy bajamos la carga para que llegués mejor al finde.',
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            'Descansar también sostiene el progreso.',
            style: ArenaText.cardTitle(
              size: 13,
              color: const Color(0xFFA6753A),
            ).copyWith(fontWeight: FontWeight.w700, height: 1.35),
          ),
          const SizedBox(height: 15),
          // Título "Enfoque de hoy"
          Text(
            'ENFOQUE DE HOY',
            style: ArenaText.eyebrow(color: const Color(0xFFA6753A)).copyWith(
              fontSize: 11,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          const _RestEnfoqueChip(
            icon: LucideIcons.stretchHorizontal,
            iconColor: ArenaTokens.primary,
            label: 'Movilidad suave',
          ),
          const SizedBox(height: 8),
          const _RestEnfoqueChip(
            icon: LucideIcons.footprints,
            iconColor: Color(0xFFA6753A),
            label: 'Caminata opcional',
          ),
          const SizedBox(height: 8),
          const _RestEnfoqueChip(
            icon: LucideIcons.shield,
            iconColor: ArenaTokens.info,
            label: 'Sin carga alta',
          ),
          const SizedBox(height: 15),
          // Botón "Ver plan de mañana"
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Plan de mañana: próximamente.'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: ArenaTokens.primary,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x5CE0561F),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.calendarDays,
                      size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Ver plan de mañana',
                    style: ArenaText.button().copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Link "Mover entreno ›" (amber)
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Mover entreno: próximamente.'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Mover entreno',
                    style: ArenaText.cardTitle(
                      size: 13,
                      color: const Color(0xFFA6753A),
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: Color(0xFFA6753A),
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

class _RestEnfoqueChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  const _RestEnfoqueChip({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECE3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 8),
          Text(
            label,
            style: ArenaText.cardTitle(size: 12).copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Week card variante rest (pills verticales en vez de bubbles) ──

class _WeekRestCard extends StatelessWidget {
  final Plan? plan;
  final SessionStats? stats;
  const _WeekRestCard({required this.plan, required this.stats});

  @override
  Widget build(BuildContext context) {
    final week = plan?.data?.weekStatus ?? const <WeekDayStatus>[];
    final trainingDays = week.where((d) => !d.isRestDay).length;
    final completed = week.where((d) => d.isCompleted).length;
    final pct = trainingDays == 0
        ? 0.0
        : (completed / trainingDays).clamp(0.0, 1.0);

    // Próximo entrenamiento: primer día !rest después de hoy.
    final todayIdx = week.indexWhere((d) => d.isToday);
    String nextDayAbbr = '—';
    if (todayIdx >= 0) {
      for (var i = todayIdx + 1; i < week.length; i++) {
        if (!week[i].isRestDay) {
          nextDayAbbr = _spanishWeekAbbr(week[i].dayIndex);
          break;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B221C16),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tu semana',
            style: ArenaText.h1().copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          // Día pills
          Row(
            children: [
              for (var i = 0; i < week.length; i++) ...[
                Expanded(child: _WeekDayPill(day: week[i])),
                if (i < week.length - 1) const SizedBox(width: 7),
              ],
            ],
          ),
          const SizedBox(height: 14),
          // Stats
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SemanaStat(
                  value: '$completed de $trainingDays',
                  label: 'COMPLETADOS',
                ),
              ),
              Expanded(
                child: _SemanaStat(value: 'Hoy', label: 'RECUPERAR'),
              ),
              Expanded(
                child: _SemanaStat(value: nextDayAbbr, label: 'PRÓXIMO'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              backgroundColor: const Color(0xFFEDE7DB),
              valueColor: const AlwaysStoppedAnimation(ArenaTokens.primary),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Hoy toca recuperar. El día cuenta como parte del plan, no como pausa perdida.',
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => context.push('/workout/calendario'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1ECE3),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: ArenaTokens.border, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ver calendario',
                      style: ArenaText.cardTitle(size: 12).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      LucideIcons.arrowRight,
                      size: 13,
                      color: ArenaTokens.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _spanishWeekAbbr(int dayIndex) {
    const abbrs = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    if (dayIndex < 0 || dayIndex > 6) return '—';
    return abbrs[dayIndex];
  }
}

/// Pill vertical para cada día en la versión rest day del card "Tu semana".
class _WeekDayPill extends StatelessWidget {
  final WeekDayStatus day;
  const _WeekDayPill({required this.day});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color letterColor;
    final Widget marker;

    if (day.isToday && day.isRestDay) {
      // HOY descanso → cream + ícono leaf amber
      bg = const Color(0xFFEFE3CC);
      border = const Color(0xFFD9C9AD);
      letterColor = const Color(0xFFA6753A);
      marker = const Icon(LucideIcons.leaf, size: 12, color: Color(0xFFA6753A));
    } else if (day.isCompleted) {
      bg = const Color(0xFFF1ECE3);
      border = ArenaTokens.border;
      letterColor = ArenaTokens.textFaint;
      marker = Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: ArenaTokens.success,
          shape: BoxShape.circle,
        ),
      );
    } else if (day.isToday) {
      bg = ArenaTokens.primaryTint;
      border = ArenaTokens.primary;
      letterColor = ArenaTokens.primary;
      marker = Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: ArenaTokens.primary,
          shape: BoxShape.circle,
        ),
      );
    } else if (!day.isCompleted && !day.isRestDay && day.isPast) {
      // Workout perdido
      bg = ArenaTokens.surface;
      border = ArenaTokens.border;
      letterColor = ArenaTokens.textFaint;
      marker = const Icon(Icons.close, size: 10, color: ArenaTokens.danger);
    } else {
      // Futuro o descanso futuro: sin marcador
      bg = ArenaTokens.surface;
      border = ArenaTokens.border;
      letterColor = ArenaTokens.textFaint;
      marker = Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Color(0xFFE5DDCF),
          shape: BoxShape.circle,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day.dayShort,
            style: ArenaText.eyebrow(color: letterColor).copyWith(
              fontSize: 11,
              letterSpacing: 0,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(height: 12, child: Center(child: marker)),
        ],
      ),
    );
  }
}

// ─── Esta semana ──────────────────────────────────────────

class _EstaSemanaCard extends StatelessWidget {
  final Plan? plan;
  final SessionStats? stats;
  const _EstaSemanaCard({required this.plan, required this.stats});

  @override
  Widget build(BuildContext context) {
    final week = plan?.data?.weekStatus ?? const <WeekDayStatus>[];
    final trainingDays = week.where((d) => !d.isRestDay).length;
    final completed = week.where((d) => d.isCompleted).length;
    final remaining = (trainingDays - completed).clamp(0, trainingDays);
    final pct = trainingDays == 0
        ? 0.0
        : (completed / trainingDays).clamp(0.0, 1.0);
    final points = stats?.thisWeekVolumeKg.round() ?? 0;
    final streak = stats?.streak ?? 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B221C16),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Esta semana',
            style: ArenaText.h1().copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SemanaStat(value: '$completed de $trainingDays', label: 'ENTRENOS'),
              ),
              Expanded(
                child: _SemanaStat(value: '$points', label: 'PUNTOS'),
              ),
              Expanded(
                child: _SemanaStat(value: '$streak días', label: 'DE RACHA'),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 10),
          Text(
            remaining == 0
                ? 'Cumpliste tu meta semanal. ¡Bien ahí!'
                : (remaining == 1
                    ? 'Te falta 1 entreno para completar tu meta semanal.'
                    : 'Te faltan $remaining entrenos para completar tu meta semanal.'),
            style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          // Chip "Ver progreso →"
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => context.push('/workout/progreso'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1ECE3),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: ArenaTokens.border, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ver progreso',
                      style: ArenaText.cardTitle(size: 12).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      LucideIcons.arrowRight,
                      size: 13,
                      color: ArenaTokens.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SemanaStat extends StatelessWidget {
  final String value;
  final String label;
  const _SemanaStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: ArenaText.h1().copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
            fontSize: 11,
            letterSpacing: 0.4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─── Próximos entrenamientos ─────────────────────────────

class _ProximosSection extends StatelessWidget {
  final Plan? plan;
  final String subtitle;
  /// Cuando true, el primer card destaca con sello naranja claro (rest day).
  final bool highlightFirst;
  const _ProximosSection({
    required this.plan,
    this.subtitle = 'Tu semana planificada',
    this.highlightFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final upcoming = plan?.data?.upcoming ?? const <UpcomingSnapshot>[];
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Próximos entrenamientos',
                  style: ArenaText.h1().copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
                    fontSize: 11,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.push('/workout/ver-todos'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ver todo',
                    style: ArenaText.cardTitle(size: 12).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 13,
                    color: ArenaTokens.ink,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ArenaTokens.border, width: 1),
            ),
            child: Text(
              'No hay próximos entrenamientos.',
              style: ArenaText.subtitle().copyWith(fontSize: 12),
            ),
          )
        else
          for (var i = 0; i < upcoming.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == upcoming.length - 1 ? 0 : 8),
              child: _ProximoCard(
                snapshot: upcoming[i],
                referenceDate: now,
                highlighted: highlightFirst && i == 0,
              ),
            ),
      ],
    );
  }
}

class _ProximoCard extends StatelessWidget {
  final UpcomingSnapshot snapshot;
  final DateTime referenceDate;
  final bool highlighted;
  const _ProximoCard({
    required this.snapshot,
    required this.referenceDate,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final workout = snapshot.workout;
    final date = referenceDate.add(Duration(days: snapshot.daysFromNow));
    final dayAbbr = _spanishDayAbbreviation(date.weekday);
    final dayNumber = date.day.toString().padLeft(2, '0');
    final isRecovery = workout.focus.toLowerCase().contains('recuperac') ||
        workout.focus.toLowerCase().contains('cardio suave');

    // El primer card después de un día de descanso lo destacamos con naranja
    // claro (#FFF0E8) y label naranja primary.
    final Color sealBg;
    final Color sealLabelFg;
    final Color sealNumberFg;
    final Color separatorColor;
    if (highlighted) {
      sealBg = const Color(0xFFFFF0E8);
      sealLabelFg = ArenaTokens.primary;
      sealNumberFg = ArenaTokens.ink;
      separatorColor = ArenaTokens.primary;
    } else if (isRecovery) {
      sealBg = const Color(0xFFEFE3CC);
      sealLabelFg = const Color(0xFFA6753A);
      sealNumberFg = const Color(0xFFA6753A);
      separatorColor = ArenaTokens.textFaint;
    } else {
      sealBg = const Color(0xFFF1ECE3);
      sealLabelFg = ArenaTokens.textSec;
      sealNumberFg = ArenaTokens.ink;
      separatorColor = ArenaTokens.textFaint;
    }

    return GestureDetector(
      onTap: () =>
          context.push('/workout/detalle-futura?workoutId=${workout.id}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArenaTokens.border, width: 1),
        ),
        child: Row(
          children: [
            // Sello de fecha
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: sealBg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayAbbr,
                    style: ArenaText.eyebrow(color: sealLabelFg).copyWith(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dayNumber,
                    style: ArenaText.h1(color: sealNumberFg).copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            // Title + meta
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workout.name,
                    style: ArenaText.cardTitle(size: 15).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${workout.exercises.length} ejercicios',
                        style: ArenaText.subtitle(color: ArenaTokens.textSec)
                            .copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '  ·  ',
                        style: ArenaText.subtitle(color: separatorColor)
                            .copyWith(fontSize: 12),
                      ),
                      Text(
                        isRecovery ? 'recuperación' : '${workout.durationMin} min',
                        style: ArenaText.subtitle(
                          color: isRecovery
                              ? const Color(0xFFA6753A)
                              : ArenaTokens.textSec,
                        ).copyWith(
                          fontSize: 12,
                          fontWeight:
                              isRecovery ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: ArenaTokens.textFaint,
            ),
          ],
        ),
      ),
    );
  }

  static String _spanishDayAbbreviation(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'LUN';
      case DateTime.tuesday:
        return 'MAR';
      case DateTime.wednesday:
        return 'MIÉ';
      case DateTime.thursday:
        return 'JUE';
      case DateTime.friday:
        return 'VIE';
      case DateTime.saturday:
        return 'SÁB';
      case DateTime.sunday:
        return 'DOM';
      default:
        return '';
    }
  }
}

// ─── Accesos rápidos ─────────────────────────────────────

class _AccesosSection extends StatelessWidget {
  const _AccesosSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accesos rápidos',
              style: ArenaText.h1().copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Lo que solés usar en tu rutina',
              style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
                fontSize: 11,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _AccesoCard(
          icon: LucideIcons.bookOpen,
          iconColor: Color(0xFFC4481A),
          iconBg: Color(0xFFF4E0D2),
          title: 'Biblioteca de ejercicios',
          subtitle: 'Buscá técnica, músculos y variantes.',
          route: '/workout/biblioteca',
        ),
        const SizedBox(height: 8),
        const _AccesoCard(
          icon: LucideIcons.history,
          iconColor: Color(0xFF1E1A16),
          iconBg: Color(0xFFF1ECE3),
          title: 'Historial',
          subtitle: 'Revisá sesiones anteriores.',
          route: '/workout/historial',
        ),
        const SizedBox(height: 8),
        const _AccesoCard(
          icon: LucideIcons.slidersHorizontal,
          iconColor: Color(0xFFA6753A),
          iconBg: Color(0xFFEFE3CC),
          title: 'Ajustar rutina',
          subtitle: 'Cambiá días, lugar o intensidad.',
          route: '/workout/ajustar',
        ),
      ],
    );
  }
}

class _AccesoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String route;
  const _AccesoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(route),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArenaTokens.border, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: ArenaText.cardTitle(size: 14).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: ArenaTokens.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Banner motivacional "DEL COACH" ─────────────────────

class _MotivCard extends StatelessWidget {
  final String message;
  const _MotivCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A16),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: ArenaTokens.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  LucideIcons.flame,
                  size: 15,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'DEL COACH',
                style: ArenaText.eyebrow(color: const Color(0xFFF4E0D2))
                    .copyWith(
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: ArenaText.cardTitle(size: 15, color: const Color(0xFFFBF9F5))
                .copyWith(
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
