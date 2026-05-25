import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../data/session/session.dart';
import '../../providers/plan_providers.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

const _monthNamesEs = <String>[
  '',
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// Calendario mensual de sesiones reales del usuario.
/// El backend reporta `sessionsBetween` para el mes mostrado; el cliente
/// solo dibuja según ese hecho.
class CalendarioScreen extends ConsumerStatefulWidget {
  const CalendarioScreen({super.key});

  @override
  ConsumerState<CalendarioScreen> createState() => _CalendarioScreenState();
}

class _CalendarioScreenState extends ConsumerState<CalendarioScreen> {
  late int _year;
  late int _month;
  int? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _prevMonth() {
    setState(() {
      if (_month == 1) {
        _month = 12;
        _year--;
      } else {
        _month--;
      }
      _selectedDay = null;
    });
  }

  void _nextMonth() {
    setState(() {
      if (_month == 12) {
        _month = 1;
        _year++;
      } else {
        _month++;
      }
      _selectedDay = null;
    });
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  String _formatDate(int year, int month, int day) =>
      '${year.toString().padLeft(4, '0')}-${_pad(month)}-${_pad(day)}';

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final start = _formatDate(_year, _month, 1);
    final end = _formatDate(_year, _month, daysInMonth);
    final range = (start: start, end: end);

    final sessionsAsync = ref.watch(sessionsBetweenProvider(range));
    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final statsAsync = ref.watch(sessionStatsProvider);
    final now = DateTime.now();
    final isCurrentMonth = now.year == _year && now.month == _month;
    final todayDay = isCurrentMonth ? now.day : -1;

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(onBack: () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: _MonthSelector(
                        monthLabel: '${_monthNamesEs[_month]} $_year',
                        onPrev: _prevMonth,
                        onNext: _nextMonth,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: _SummaryCard(
                        stats: statsAsync.valueOrNull,
                        monthSessions: sessionsAsync.valueOrNull ?? const [],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                      child: sessionsAsync.when(
                        loading: () => const SizedBox(
                          height: 280,
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: ArenaTokens.primary)),
                        ),
                        error: (e, _) => Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text('Error: $e',
                              style: ArenaText.subtitle(
                                  color: ArenaTokens.danger)),
                        ),
                        data: (sessions) {
                          final byDay = _indexByDay(sessions);
                          return _CalendarGrid(
                            year: _year,
                            month: _month,
                            daysInMonth: daysInMonth,
                            todayDay: todayDay,
                            selectedDay: _selectedDay,
                            sessionsByDay: byDay,
                            onTapDay: (d) =>
                                setState(() => _selectedDay = d),
                          );
                        },
                      ),
                    ),
                    if (_selectedDay != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: _DayDetail(
                          year: _year,
                          month: _month,
                          day: _selectedDay!,
                          isToday: _selectedDay == todayDay,
                          session: _findSessionForDay(
                              sessionsAsync.valueOrNull ?? const [],
                              _selectedDay!),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: _UpcomingFromPlan(plan: planAsync.valueOrNull),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: AppButton(
                label: 'Ver todos los entrenamientos',
                variant: AppButtonVariant.surface,
                leading: const Icon(LucideIcons.list, size: 16, color: ArenaTokens.ink),
                onPressed: () => context.push('/workout/ver-todos'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<int, WorkoutSession> _indexByDay(List<WorkoutSession> sessions) {
    final map = <int, WorkoutSession>{};
    for (final s in sessions) {
      // Solo completed cuenta para el grid; abandoned se ignora visualmente.
      if (s.status != 'completed') continue;
      final day = int.tryParse(s.localDate.split('-').last);
      if (day != null) map[day] = s;
    }
    return map;
  }

  WorkoutSession? _findSessionForDay(List<WorkoutSession> sessions, int day) {
    try {
      return sessions.firstWhere((s) =>
          s.status == 'completed' &&
          int.tryParse(s.localDate.split('-').last) == day);
    } catch (_) {
      return null;
    }
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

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
                color: ArenaTokens.carbon,
                shape: BoxShape.circle,
              ),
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
                Text('Calendario',
                    style: ArenaText.h1().copyWith(fontSize: 22)),
                const SizedBox(height: 2),
                Text('Tus sesiones por día',
                    style: ArenaText.subtitle()
                        .copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  final String monthLabel;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const _MonthSelector({
    required this.monthLabel,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _RoundBtn(icon: LucideIcons.chevronLeft, onTap: onPrev),
        Text(monthLabel, style: ArenaText.h1().copyWith(fontSize: 18)),
        _RoundBtn(icon: LucideIcons.chevronRight, onTap: onNext),
      ],
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          shape: BoxShape.circle,
          border: Border.all(color: ArenaTokens.border),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: ArenaTokens.carbon),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final SessionStats? stats;
  final List<WorkoutSession> monthSessions;
  const _SummaryCard({required this.stats, required this.monthSessions});

  @override
  Widget build(BuildContext context) {
    final completed =
        monthSessions.where((s) => s.status == 'completed').length;
    final streak = stats?.streak ?? 0;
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.flame,
                    size: 18, color: ArenaTokens.primary),
                const SizedBox(width: 10),
                Text('$streak días',
                    style: ArenaText.cardTitle(
                        size: 15, color: ArenaTokens.primary)),
                const SizedBox(width: 8),
                const _Dot(color: ArenaTokens.primary),
                const SizedBox(width: 8),
                Text(
                  streak > 0 ? 'racha activa' : 'arrancá una nueva racha',
                  style: ArenaText.subtitle()
                      .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _StatCol(
                      value: '$completed',
                      label: 'sesiones del mes',
                      color: ArenaTokens.ink)),
              Container(width: 1, height: 36, color: ArenaTokens.inset),
              Expanded(
                  child: _StatCol(
                      value: '${stats?.totalSessions ?? 0}',
                      label: 'totales',
                      color: const Color(0xFF5E9B68))),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _StatCol(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: ArenaText.h1(color: color).copyWith(fontSize: 24)),
        const SizedBox(height: 4),
        Text(label,
            style: ArenaText.eyebrow().copyWith(
              fontSize: 10,
              letterSpacing: 0,
              fontWeight: FontWeight.w700,
            )),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 4,
        height: 4,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

class _CalendarGrid extends StatelessWidget {
  final int year;
  final int month;
  final int daysInMonth;
  final int todayDay;
  final int? selectedDay;
  final Map<int, WorkoutSession> sessionsByDay;
  final ValueChanged<int> onTapDay;

  const _CalendarGrid({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.todayDay,
    required this.selectedDay,
    required this.sessionsByDay,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    // Lunes=0 ... Domingo=6 (independiente del Locale).
    final first = DateTime(year, month, 1).weekday; // 1=Mon, ..., 7=Sun
    final firstDayWeekday = first - 1; // 0=Mon ... 6=Sun

    final cells = <Widget>[];
    for (int row = 0; row < 6; row++) {
      final rowCells = <Widget>[];
      for (int col = 0; col < 7; col++) {
        final cellIndex = row * 7 + col;
        final dayNum = cellIndex - firstDayWeekday + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          rowCells.add(const Expanded(child: SizedBox(height: 44)));
        } else {
          final hasSession = sessionsByDay.containsKey(dayNum);
          final isToday = dayNum == todayDay;
          final isSelected = dayNum == selectedDay;
          rowCells.add(Expanded(
            child: GestureDetector(
              onTap: () => onTapDay(dayNum),
              behavior: HitTestBehavior.opaque,
              child: _DayCell(
                day: dayNum,
                hasSession: hasSession,
                isToday: isToday,
                isSelected: isSelected,
              ),
            ),
          ));
        }
      }
      cells.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: rowCells),
      ));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
            child: Row(
              children: [
                for (final d in const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'])
                  Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: ArenaText.eyebrow(color: ArenaTokens.textFaint)
                            .copyWith(
                          fontSize: 10,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ...cells,
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final bool hasSession;
  final bool isToday;
  final bool isSelected;
  const _DayCell({
    required this.day,
    required this.hasSession,
    required this.isToday,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    FontWeight fw;

    if (isToday) {
      bg = ArenaTokens.primary;
      fg = ArenaTokens.surface;
      fw = FontWeight.w800;
    } else if (hasSession) {
      bg = const Color(0xFFD4E6D2);
      fg = ArenaTokens.ink;
      fw = FontWeight.w700;
    } else {
      bg = Colors.transparent;
      fg = ArenaTokens.textFaint;
      fw = FontWeight.w600;
    }

    return SizedBox(
      height: 44,
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: isSelected && !isToday
                  ? Border.all(color: ArenaTokens.primary, width: 2)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text('$day',
                style: ArenaText.subtitle(color: fg)
                    .copyWith(fontSize: 13, fontWeight: fw)),
          ),
          const SizedBox(height: 3),
          if (hasSession)
            const Icon(LucideIcons.flame, size: 9, color: ArenaTokens.primary)
          else
            const SizedBox(height: 9),
        ],
      ),
    );
  }
}

class _DayDetail extends StatelessWidget {
  final int year;
  final int month;
  final int day;
  final bool isToday;
  final WorkoutSession? session;

  const _DayDetail({
    required this.year,
    required this.month,
    required this.day,
    required this.isToday,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final dayName = _shortDayName(DateTime(year, month, day).weekday);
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
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isToday ? ArenaTokens.primary : ArenaTokens.inset,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(dayName,
                        style: ArenaText.eyebrow(
                                color: isToday ? ArenaTokens.surface : ArenaTokens.ink)
                            .copyWith(
                                fontSize: 9,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w800)),
                    Text('$day',
                        style: ArenaText.h1(
                                color: isToday ? ArenaTokens.surface : ArenaTokens.ink)
                            .copyWith(fontSize: 18)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session != null
                          ? session!.workoutName
                          : (isToday ? 'Hoy' : 'Sin sesión'),
                      style: ArenaText.h1().copyWith(fontSize: 17),
                    ),
                    if (session != null && session!.durationSeconds != null)
                      Text(
                        '${(session!.durationSeconds! / 60).round()} min · ${session!.totalSets} sets',
                        style: ArenaText.subtitle()
                            .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (session == null && !isToday) ...[
            const SizedBox(height: 10),
            Text(
              'No entrenaste este día.',
              style: ArenaText.subtitle().copyWith(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  String _shortDayName(int weekday) {
    const names = ['', 'LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];
    return names[weekday];
  }
}

class _UpcomingFromPlan extends StatelessWidget {
  final Plan? plan;
  const _UpcomingFromPlan({required this.plan});

  @override
  Widget build(BuildContext context) {
    final upcoming = plan?.data?.upcoming ?? const <UpcomingSnapshot>[];
    if (upcoming.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Próximos del plan',
                      style: ArenaText.h1().copyWith(fontSize: 17)),
                  const SizedBox(height: 2),
                  Text('Lo que viene esta semana',
                      style: ArenaText.subtitle()
                          .copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final u in upcoming)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ArenaTokens.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                        color: ArenaTokens.bg,
                        borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(u.day.substring(0, 3).toUpperCase(),
                            style: ArenaText.eyebrow().copyWith(
                                fontSize: 10,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w800)),
                        Text(
                            u.daysFromNow == 1 ? 'mañana' : '+${u.daysFromNow}d',
                            style: ArenaText.h1().copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.workout.name,
                            style: ArenaText.cardTitle(size: 15)),
                        const SizedBox(height: 3),
                        Text(
                          '${u.workout.exercises.length} ejercicios · ${u.workout.durationMin} min',
                          style: ArenaText.subtitle().copyWith(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
