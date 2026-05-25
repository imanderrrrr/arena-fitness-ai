import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/session/session.dart';
import '../../providers/plan_providers.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';

/// Resumen de progreso a partir de sesiones reales y stats del backend.
/// No incluye "peso corporal" ni "récords" — esas requieren features
/// que aún no existen (registro de peso, PR tracking).
class ProgresoScreen extends ConsumerWidget {
  const ProgresoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(sessionStatsProvider);
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    // Últimos 7 días: rango clientDate-6 → clientDate.
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 6));
    final range = (
      start: formatClientDate(start),
      end: formatClientDate(now),
    );
    final weekSessionsAsync = ref.watch(sessionsBetweenProvider(range));

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              title: 'Progreso',
              subtitle: 'Tus últimos 7 días',
              onBack: () => context.pop(),
              onCalendar: () => context.push('/workout/calendario'),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: statsAsync.when(
                        loading: () => const _HeroSkeleton(),
                        error: (e, _) => _HeroError(message: e.toString()),
                        data: (s) => _HeroResumen(stats: s),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: _MetricsGrid(stats: statsAsync.valueOrNull),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: weekSessionsAsync.when(
                        loading: () => const SizedBox(
                          height: 220,
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: ArenaTokens.primary)),
                        ),
                        error: (e, _) =>
                            _HeroError(message: 'Error: $e'),
                        data: (sessions) =>
                            _EvolucionCard(sessions: sessions, endDate: now),
                      ),
                    ),
                    if (planAsync.valueOrNull?.data?.coach != null)
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: _CoachCard(
                            message: planAsync
                                .valueOrNull!.data!.coach.currentTip()),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback onCalendar;
  const _TopBar({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.onCalendar,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                  color: ArenaTokens.carbon, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.arrowLeft,
                  size: 18, color: ArenaTokens.surface),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ArenaText.h1().copyWith(fontSize: 24)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: ArenaText.subtitle()
                        .copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCalendar,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border),
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.calendar,
                  size: 18, color: ArenaTokens.carbon),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroResumen extends StatelessWidget {
  final SessionStats stats;
  const _HeroResumen({required this.stats});

  @override
  Widget build(BuildContext context) {
    final planned = stats.weekTotalPlanned;
    final done = stats.weekCompletedCount;
    final pct = planned == 0 ? 0.0 : (done / planned).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ESTA SEMANA',
            style: ArenaText.eyebrow(color: ArenaTokens.primaryPress).copyWith(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      planned == 0
                          ? 'Tu plan aún no marca entrenos esta semana'
                          : '$done de $planned entrenos',
                      style: ArenaText.h1().copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${stats.thisWeekVolumeKg.toStringAsFixed(0)} kg de volumen total',
                      style: ArenaText.subtitle().copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _Ring(percent: pct, label: '${(pct * 100).round()}%'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double percent;
  final String label;
  const _Ring({required this.percent, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CustomPaint(painter: _RingPainter(percent: percent)),
          ),
          Text(label, style: ArenaText.h1().copyWith(fontSize: 18)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double percent;
  _RingPainter({required this.percent});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = const Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    final bg = Paint()
      ..color = ArenaTokens.inset
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 6.2832, false, bg);

    final fg = Paint()
      ..color = ArenaTokens.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -1.5708, 6.2832 * percent.clamp(0, 1), false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.percent != percent;
}

class _MetricsGrid extends StatelessWidget {
  final SessionStats? stats;
  const _MetricsGrid({required this.stats});

  String _formatHours(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final s = stats ?? SessionStats.empty;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'RACHA',
                value: '${s.streak} días',
                trend: s.streak > 0 ? 'seguís activo' : 'arrancá una nueva',
                valueColor: ArenaTokens.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'ENTRENOS',
                value: '${s.weekCompletedCount}/${s.weekTotalPlanned}',
                trend: 'meta semanal',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'VOLUMEN',
                value: '${s.thisWeekVolumeKg.toStringAsFixed(0)} kg',
                trend: 'esta semana',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'TIEMPO TOTAL',
                value: _formatHours(s.totalDurationMinutes),
                trend: '${s.totalSessions} sesiones',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String trend;
  final Color valueColor;
  const _MetricCard({
    required this.label,
    required this.value,
    required this.trend,
    this.valueColor = ArenaTokens.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  ArenaText.eyebrow().copyWith(fontSize: 10, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Text(value, style: ArenaText.h1(color: valueColor).copyWith(fontSize: 22)),
          const SizedBox(height: 6),
          Text(trend,
              style: ArenaText.subtitle()
                  .copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _EvolucionCard extends StatelessWidget {
  final List<WorkoutSession> sessions;
  final DateTime endDate;
  const _EvolucionCard({required this.sessions, required this.endDate});

  @override
  Widget build(BuildContext context) {
    // 7 columnas. Para cada día: volumen total de las sessions completed.
    final days = <DateTime>[];
    for (var i = 6; i >= 0; i--) {
      days.add(DateTime(endDate.year, endDate.month, endDate.day)
          .subtract(Duration(days: i)));
    }

    final volByDay = <String, double>{};
    for (final s in sessions) {
      if (s.status != 'completed') continue;
      volByDay.update(
        s.localDate,
        (v) => v + s.totalVolumeKg,
        ifAbsent: () => s.totalVolumeKg,
      );
    }

    final maxVol =
        volByDay.values.fold<double>(0, (a, b) => b > a ? b : a);
    final hasAny = maxVol > 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Evolución', style: ArenaText.h1().copyWith(fontSize: 17)),
                  const SizedBox(height: 2),
                  Text('Volumen · últimos 7 días',
                      style: ArenaText.subtitle().copyWith(
                          fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ArenaTokens.inset,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${sessions.where((s) => s.status == 'completed').length} sesiones',
                    style: ArenaText.cardTitle(size: 11)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 155,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  _Bar(
                    day: d,
                    isToday: _isSameDay(d, DateTime.now()),
                    volume: volByDay[formatClientDate(d)] ?? 0,
                    maxVolume: hasAny ? maxVol : 1,
                  ),
              ],
            ),
          ),
          if (!hasAny) ...[
            const SizedBox(height: 12),
            Text(
              'Todavía no hay sesiones registradas en los últimos 7 días.',
              style: ArenaText.subtitle()
                  .copyWith(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _Bar extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final double volume;
  final double maxVolume;

  const _Bar({
    required this.day,
    required this.isToday,
    required this.volume,
    required this.maxVolume,
  });

  static const _short = ['', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final h = maxVolume == 0 ? 4.0 : (volume / maxVolume * 125).clamp(4.0, 125.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 16,
          height: h,
          decoration: BoxDecoration(
            color: volume > 0
                ? (isToday ? ArenaTokens.primary : ArenaTokens.primaryTint)
                : ArenaTokens.border,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _short[day.weekday],
          style: ArenaText.subtitle(
            color: isToday ? ArenaTokens.ink : ArenaTokens.textSec,
          ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _CoachCard extends StatelessWidget {
  final String message;
  const _CoachCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'COACH',
                style: ArenaText.eyebrow(color: ArenaTokens.primaryPress).copyWith(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: ArenaText.subtitle(color: ArenaTokens.ink).copyWith(
                fontSize: 14, fontWeight: FontWeight.w700, height: 1.35),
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const SizedBox(
        height: 110,
        child: Center(
            child:
                CircularProgressIndicator(color: ArenaTokens.primaryPress)),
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
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(message,
          style: ArenaText.subtitle(color: ArenaTokens.danger)),
    );
  }
}
