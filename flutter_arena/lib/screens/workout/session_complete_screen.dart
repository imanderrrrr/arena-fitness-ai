import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/session/session.dart';
import '../../providers/plan_providers.dart';
import '../../providers/session_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/home_header.dart';

class SessionCompleteScreen extends ConsumerWidget {
  final String? sessionId;
  const SessionCompleteScreen({super.key, this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (sessionId == null) {
      return _shell(context,
          child: const _CenteredText('No hay sesión que mostrar.'));
    }
    final sessionAsync = ref.watch(sessionByIdProvider(sessionId!));
    return sessionAsync.when(
      loading: () => _shell(context,
          child: const Center(
              child: CircularProgressIndicator(color: ArenaTokens.primary))),
      error: (e, _) =>
          _shell(context, child: _CenteredText('Error: $e', danger: true)),
      data: (session) {
        if (session == null) {
          return _shell(context,
              child: const _CenteredText('Sesión no encontrada.'));
        }
        return _Body(session: session);
      },
    );
  }

  Widget _shell(BuildContext context, {required Widget child}) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            children: [
              Expanded(child: child),
              AppButton(
                label: 'Listo',
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final WorkoutSession session;
  const _Body({required this.session});

  String get _durationLabel {
    final secs = session.durationSeconds ?? 0;
    if (secs <= 0) return '';
    final mins = (secs / 60).round();
    if (mins < 60) return '$mins min';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}min';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final coachMessage =
        planAsync.valueOrNull?.data?.coach.currentTip();
    final subtitle = [
      session.workoutName,
      if (_durationLabel.isNotEmpty) _durationLabel,
      if (session.totalSets > 0) '${session.totalSets} sets',
    ].join(' · ');

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ArenaTokens.primaryTint,
                  border: Border.all(color: ArenaTokens.primary),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                      color: ArenaTokens.carbon, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Icon(LucideIcons.check,
                      size: 36, color: ArenaTokens.surface),
                ),
              ),
              const SizedBox(height: 18),
              Text('¡Lo cerraste!',
                  textAlign: TextAlign.center,
                  style: ArenaText.h1().copyWith(fontSize: 28)),
              const SizedBox(height: 6),
              Text(subtitle,
                  textAlign: TextAlign.center, style: ArenaText.subtitle()),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                      child: _Stat(
                          label: 'Volumen',
                          value:
                              '${session.totalVolumeKg.toStringAsFixed(1)} kg')),
                  const SizedBox(width: 10),
                  Expanded(
                      child:
                          _Stat(label: 'Sets', value: '${session.totalSets}')),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _Stat(
                          label: 'Duración',
                          value: _durationLabel.isEmpty ? '—' : _durationLabel)),
                ],
              ),
              const Spacer(),
              if (coachMessage != null)
                CoachBand(icon: LucideIcons.heart, message: coachMessage),
              const SizedBox(height: 14),
              AppButton(
                label: 'Listo',
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ArenaText.eyebrow().copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Text(value, style: ArenaText.cardTitle(size: 14)),
        ],
      ),
    );
  }
}

class _CenteredText extends StatelessWidget {
  final String text;
  final bool danger;
  const _CenteredText(this.text, {this.danger = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: ArenaText.subtitle(
              color: danger ? ArenaTokens.danger : ArenaTokens.textSec),
        ),
      ),
    );
  }
}
