import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/session/session.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';

class HistorialRutinasScreen extends ConsumerWidget {
  const HistorialRutinasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(sessionHistoryProvider);
    final statsAsync = ref.watch(sessionStatsProvider);

    return DetailScaffold(
      title: 'Historial',
      subtitle: 'Últimas sesiones',
      body: historyAsync.when(
        loading: () => const SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator(color: ArenaTokens.primary)),
        ),
        error: (e, _) => _ErrorText('No pude cargar el historial: $e'),
        data: (sessions) => _HistoryContent(
          sessions: sessions,
          stats: statsAsync.valueOrNull ?? SessionStats.empty,
        ),
      ),
      actions: const [],
    );
  }
}

class _HistoryContent extends StatelessWidget {
  final List<WorkoutSession> sessions;
  final SessionStats stats;
  const _HistoryContent({required this.sessions, required this.stats});

  String _formatHours(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(LucideIcons.dumbbell, size: 48, color: ArenaTokens.textFaint),
            const SizedBox(height: 12),
            Text('Sin sesiones todavía',
                style: ArenaText.h1().copyWith(fontSize: 18)),
            const SizedBox(height: 6),
            Text('Cuando completes tu primer entreno, aparece acá.',
                textAlign: TextAlign.center,
                style: ArenaText.subtitle().copyWith(fontSize: 13)),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ArenaTokens.surface,
            border: Border.all(color: ArenaTokens.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                  child: _SummaryStat(
                      label: 'Sesiones',
                      value: '${stats.totalSessions}',
                      icon: LucideIcons.dumbbell)),
              Container(width: 1, height: 50, color: ArenaTokens.border),
              Expanded(
                  child: _SummaryStat(
                      label: 'Tiempo total',
                      value: _formatHours(stats.totalDurationMinutes),
                      icon: LucideIcons.timer)),
              Container(width: 1, height: 50, color: ArenaTokens.border),
              Expanded(
                  child: _SummaryStat(
                      label: 'Racha',
                      value: '${stats.streak}d',
                      icon: LucideIcons.flame)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final s in sessions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SessionRow(session: s),
          ),
      ],
    );
  }
}

class _SessionRow extends StatelessWidget {
  final WorkoutSession session;
  const _SessionRow({required this.session});

  String _relativeDate(String localDate) {
    final parts = localDate.split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final diff = todayDate.difference(date).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    if (diff < 7) return 'Hace $diff días';
    return localDate; // YYYY-MM-DD
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = session.status == 'completed';
    final duration = (session.durationSeconds ?? 0) ~/ 60;
    final pieces = [
      _relativeDate(session.localDate),
      if (duration > 0) '$duration min',
      if (session.totalVolumeKg > 0)
        '${session.totalVolumeKg.toStringAsFixed(0)} kg',
      if (!isCompleted) 'abandonada',
    ];

    return ListRowCard(
      icon: isCompleted ? LucideIcons.checkCircle : LucideIcons.xCircle,
      iconBg: isCompleted ? ArenaTokens.primaryTint : ArenaTokens.inset,
      iconColor: isCompleted ? ArenaTokens.primaryPress : ArenaTokens.textSec,
      title: session.workoutName,
      subtitle: pieces.join(' · '),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _SummaryStat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: ArenaTokens.primary),
        const SizedBox(height: 6),
        Text(value, style: ArenaText.h1().copyWith(fontSize: 22, height: 1.0)),
        const SizedBox(height: 2),
        Text(label, style: ArenaText.subtitle().copyWith(fontSize: 11)),
      ],
    );
  }
}

class _ErrorText extends StatelessWidget {
  final String message;
  const _ErrorText(this.message);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message,
          textAlign: TextAlign.center,
          style: ArenaText.subtitle(color: ArenaTokens.danger)),
    );
  }
}
