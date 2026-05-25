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

/// Vista completa de los próximos entrenamientos del plan activo.
/// Muestra calendario semanal (weekStatus) + los 3 entrenamientos más próximos
/// (upcoming) con navegación al detalle.
class VerTodosEntrenamientosScreen extends ConsumerWidget {
  const VerTodosEntrenamientosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return planAsync.when(
      loading: () => const DetailScaffold(
        title: 'Todos tus entrenos',
        subtitle: 'Esta semana',
        body: SizedBox(
          height: 200,
          child: Center(
            child: CircularProgressIndicator(color: ArenaTokens.primary),
          ),
        ),
      ),
      error: (e, _) => DetailScaffold(
        title: 'Todos tus entrenos',
        subtitle: 'Esta semana',
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('No pude cargar tus entrenos: $e',
              style: ArenaText.subtitle(color: ArenaTokens.danger)),
        ),
      ),
      data: (plan) => _Content(plan: plan),
    );
  }
}

class _Content extends StatelessWidget {
  final Plan? plan;
  const _Content({required this.plan});

  @override
  Widget build(BuildContext context) {
    final data = plan?.data;
    final weekStatus = data?.weekStatus ?? const <WeekDayStatus>[];
    final upcoming = data?.upcoming ?? const <UpcomingSnapshot>[];
    // El user pidió "los próximos 3 días". Si hay más en el plan los corto.
    final proximos = upcoming.take(3).toList();
    final activeCount = weekStatus.where((d) => !d.isRestDay).length;

    return DetailScaffold(
      title: 'Todos tus entrenos',
      subtitle: 'Esta semana',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Calendario semanal con sello en días con entreno.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Próximos', style: ArenaText.cardTitle(size: 14)),
                    Text(
                      activeCount == 1 ? '1 día' : '$activeCount días',
                      style: ArenaText.subtitle().copyWith(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (weekStatus.isEmpty)
                  Text(
                    'Sin plan activo.',
                    style: ArenaText.subtitle().copyWith(fontSize: 12),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final day in weekStatus) _CalendarDot(day: day),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Lista de próximos 3 entrenos.
          if (proximos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No hay próximos entrenamientos esta semana.',
                  style: ArenaText.subtitle().copyWith(fontSize: 13),
                ),
              ),
            )
          else
            for (var i = 0; i < proximos.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == proximos.length - 1 ? 0 : 10,
                ),
                child: _UpcomingRow(snapshot: proximos[i]),
              ),

          const SizedBox(height: 14),
          const CoachBand(
            icon: LucideIcons.calendar,
            message: 'Si te pierdes uno, no pasa nada. Movemos la semana.',
          ),
        ],
      ),
      actions: const [
        AppButton(label: 'Ajustar mi rutina', variant: AppButtonVariant.surface),
      ],
    );
  }
}

class _CalendarDot extends StatelessWidget {
  final WeekDayStatus day;
  const _CalendarDot({required this.day});

  @override
  Widget build(BuildContext context) {
    final hasWorkout = !day.isRestDay;
    final Color bg;
    final Color? iconColor;
    if (day.isToday && hasWorkout) {
      bg = ArenaTokens.primary;
      iconColor = Colors.white;
    } else if (hasWorkout && day.isCompleted) {
      bg = ArenaTokens.primaryTint;
      iconColor = ArenaTokens.primaryPress;
    } else if (hasWorkout) {
      bg = ArenaTokens.primary.withOpacity(0.18);
      iconColor = ArenaTokens.primary;
    } else {
      bg = ArenaTokens.inset;
      iconColor = null;
    }

    return Column(
      children: [
        Text(
          day.dayShort,
          style: ArenaText.eyebrow().copyWith(
            fontSize: 10,
            letterSpacing: 0,
            fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: hasWorkout
              ? Icon(
                  day.isCompleted ? LucideIcons.check : LucideIcons.dumbbell,
                  size: 12,
                  color: iconColor,
                )
              : null,
        ),
      ],
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  final UpcomingSnapshot snapshot;
  const _UpcomingRow({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final w = snapshot.workout;
    final whenLabel = snapshot.daysFromNow == 0
        ? 'Hoy · ${snapshot.day}'
        : snapshot.daysFromNow == 1
            ? 'Mañana · ${snapshot.day}'
            : snapshot.day;
    return ListRowCard(
      icon: LucideIcons.dumbbell,
      title: w.name,
      subtitle: '$whenLabel · ${w.durationMin} min',
      iconBg: ArenaTokens.primaryTint,
      iconColor: ArenaTokens.primaryPress,
      onTap: () =>
          context.push('/workout/detalle-futura?workoutId=${w.id}'),
    );
  }
}
