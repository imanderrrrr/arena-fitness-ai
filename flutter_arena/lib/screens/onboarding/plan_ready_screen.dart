import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/plan/plan.dart';
import '../../data/profile/profile_repository.dart';
import '../../providers/plan_providers.dart';
import '../../providers/profile_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Resumen del plan recién generado. Tap "Ver mi plan" → completeOnboarding
/// → router redirige a /home.
class PlanReadyScreen extends ConsumerStatefulWidget {
  const PlanReadyScreen({super.key});

  @override
  ConsumerState<PlanReadyScreen> createState() => _PlanReadyScreenState();
}

class _PlanReadyScreenState extends ConsumerState<PlanReadyScreen> {
  bool _completing = false;

  Future<void> _viewPlan() async {
    setState(() => _completing = true);
    try {
      await ref.read(profileRepositoryProvider).completeOnboarding();
      ref.invalidate(currentProfileProvider);
      // Navegación explícita: si el usuario ya tenía onboarding_completed=true
      // (regen post-onboarding), invalidar el provider no genera diff y el
      // router no redirige. Empujamos a /home a mano para cubrir ese caso.
      if (mounted) context.go('/home');
    } on ProfileRepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: ArenaTokens.danger),
      );
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(currentPlanProvider);

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: planAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: ArenaTokens.primary),
          ),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No pude cargar tu plan: $e',
                textAlign: TextAlign.center,
                style: ArenaText.subtitle(color: ArenaTokens.danger),
              ),
            ),
          ),
          data: (plan) => _buildContent(plan?.data),
        ),
      ),
    );
  }

  Widget _buildContent(PlanData? data) {
    if (data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No hay plan generado todavía', style: ArenaText.h1().copyWith(fontSize: 20)),
              const SizedBox(height: 12),
              AppButton(
                label: 'Generar plan',
                onPressed: () => context.go('/onboarding/loading'),
              ),
            ],
          ),
        ),
      );
    }

    final activeDays = data.weeklySchedule.where((d) => !d.restDay).length;
    final firstWorkout = data.workouts.isNotEmpty ? data.workouts.first : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PlanPill(),
                  const SizedBox(height: 12),
                  Text(
                    data.summary.headline,
                    textAlign: TextAlign.center,
                    style: ArenaText.h1().copyWith(fontSize: 28, height: 1.1),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data.summary.motivation,
                    textAlign: TextAlign.center,
                    style: ArenaText.subtitle(),
                  ),
                  const SizedBox(height: 18),
                  _ObjetivoHero(headline: data.summary.headline),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _BentoCell(
                        label: 'Entrenamiento',
                        value: '$activeDays días',
                        sub: 'por semana',
                        icon: LucideIcons.dumbbell,
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _BentoCell(
                        label: 'Primera rutina',
                        value: firstWorkout?.name ?? 'Tu plan',
                        sub: firstWorkout != null ? '${firstWorkout.durationMin} min' : null,
                        icon: LucideIcons.zap,
                      )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _BentoCell(
                        label: 'Proteína',
                        value: '${data.nutrition.proteinG} g',
                        sub: 'diarios',
                        icon: LucideIcons.dumbbell,
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _BentoCell(
                        label: 'Mensaje del coach',
                        value: data.coach.tone,
                        icon: LucideIcons.heart,
                        dark: true,
                      )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _CaloriesCell(calories: data.summary.dailyCalories),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: ArenaTokens.primaryTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(LucideIcons.messageCircle, size: 18, color: ArenaTokens.primaryPress),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            data.coach.openingMessage,
                            style: ArenaText.subtitle(color: ArenaTokens.ink).copyWith(fontSize: 13, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Ver mi plan',
            loading: _completing,
            onPressed: _completing ? null : _viewPlan,
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => context.go('/onboarding/step1'),
            child: SizedBox(
              height: 32,
              child: Center(
                child: Text('Ajustar mis datos', style: ArenaText.cardTitle(size: 14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: ArenaTokens.carbon,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.check, size: 13, color: ArenaTokens.surface),
            const SizedBox(width: 6),
            Text(
              'PLAN LISTO',
              style: ArenaText.eyebrow(color: ArenaTokens.surface).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObjetivoHero extends StatelessWidget {
  final String headline;
  const _ObjetivoHero({required this.headline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B221C16),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('OBJETIVO', style: ArenaText.eyebrow()),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ArenaTokens.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.flame, size: 18, color: ArenaTokens.primaryPress),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            headline,
            style: ArenaText.h1().copyWith(fontSize: 22, height: 1.15),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BentoCell extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData icon;
  final bool dark;
  const _BentoCell({
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = dark ? ArenaTokens.carbon : ArenaTokens.surface;
    final fg = dark ? ArenaTokens.surface : ArenaTokens.ink;
    final fgSec = dark ? const Color(0xFFA39B8B) : ArenaTokens.textSec;
    final iconBg = dark ? Colors.white.withValues(alpha: 0.08) : ArenaTokens.primaryTint;
    final iconColor = dark ? const Color(0xFFE0B18D) : ArenaTokens.primaryPress;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        border: dark ? null : Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(label, style: ArenaText.eyebrow(color: fgSec).copyWith(fontSize: 10)),
          const SizedBox(height: 2),
          Text(
            value,
            style: ArenaText.cardTitle(size: 15, color: fg),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: ArenaText.cardDesc(color: fgSec).copyWith(fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _CaloriesCell extends StatelessWidget {
  final int calories;
  const _CaloriesCell({required this.calories});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: ArenaTokens.ocreTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CALORÍAS', style: ArenaText.eyebrow(color: ArenaTokens.ocre).copyWith(fontSize: 10)),
              const SizedBox(height: 4),
              Text(
                'Sugeridas para vos',
                style: ArenaText.cardTitle(size: 15),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$calories',
                    style: ArenaText.h1().copyWith(fontSize: 28, height: 1.0),
                  ),
                  const SizedBox(width: 4),
                  Text('kcal', style: ArenaText.cardDesc(color: ArenaTokens.ocre)),
                ],
              ),
              Text('por día', style: ArenaText.cardDesc(color: ArenaTokens.ocre).copyWith(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
