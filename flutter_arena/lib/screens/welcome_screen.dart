import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/auth/auth_repository.dart';
import '../providers/auth_providers.dart';
import '../theme.dart';
import '../widgets/app_button.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signIn = ref.watch(signInControllerProvider);

    ref.listen<AsyncValue<void>>(signInControllerProvider, (_, next) {
      if (next is AsyncError) {
        final err = next.error;
        if (err is AuthCancelled) return;
        final message = err is AuthFailure ? err.message : '$err';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: ArenaTokens.danger),
        );
      }
    });

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _HeroCard(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tu plan fitness,\nhecho para vos',
                    style: ArenaText.h1().copyWith(fontSize: 32, height: 1.05, letterSpacing: -0.8),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Entrená, comé mejor y medí tu progreso con un coach IA hecho para vos.',
                    style: ArenaText.subtitle(),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                children: [
                  AppButton(
                    label: 'Continuar con Google',
                    variant: AppButtonVariant.surface,
                    leading: SvgPicture.asset('assets/icons/google.svg', width: 18, height: 18),
                    loading: signIn.isLoading,
                    onPressed: signIn.isLoading
                        ? null
                        : () => ref.read(signInControllerProvider.notifier).signInWithGoogle(),
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Crear cuenta con correo',
                    variant: AppButtonVariant.dark,
                    leading: const Icon(LucideIcons.mail, size: 18, color: ArenaTokens.surface),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Email/password — próximo paso.')),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  AppButton(
                    label: '¿Ya tenés cuenta? Iniciá sesión',
                    variant: AppButtonVariant.ghost,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tu plan se adapta a tu objetivo, nivel y realidad.',
                    textAlign: TextAlign.center,
                    style: ArenaText.cardDesc(color: ArenaTokens.textFaint).copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 380,
      decoration: BoxDecoration(
        color: ArenaTokens.carbon,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -80,
            top: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [ArenaTokens.primary.withValues(alpha: 0.55), Colors.transparent],
                  stops: const [0.0, 0.7],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: ArenaTokens.primary, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'FIT · AI · ARENA',
                      style: ArenaText.eyebrow(color: const Color(0xFFE0B18D)).copyWith(letterSpacing: 2.42),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0, right: 0,
                        child: _Chip(
                          icon: LucideIcons.sparkles,
                          label: 'AI Boost',
                          iconColor: ArenaTokens.primary,
                          textColor: Colors.white,
                          bg: Colors.white.withValues(alpha: 0.08),
                          border: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      Positioned(
                        top: 50, left: 0,
                        child: _Chip(
                          icon: LucideIcons.dumbbell,
                          label: 'Fuerza',
                          iconColor: const Color(0xFFF4B292),
                          textColor: const Color(0xFFF4B292),
                          bg: ArenaTokens.primary.withValues(alpha: 0.16),
                          border: ArenaTokens.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      Positioned(right: 0, bottom: 0, child: _PlanCard()),
                    ],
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

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;
  final Color bg;
  final Color border;

  const _Chip({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.textColor,
    required this.bg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: ArenaText.eyebrow(color: textColor).copyWith(letterSpacing: 0.4, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 40, offset: const Offset(0, 20)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('AI PLAN', style: ArenaText.eyebrow()),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ArenaTokens.primaryTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '87%',
                  style: ArenaText.eyebrow(color: ArenaTokens.primaryPress).copyWith(letterSpacing: 0, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Plan personalizado', style: ArenaText.cardTitle()),
          const SizedBox(height: 4),
          Text('Listo para tu próxima sesión', style: ArenaText.cardDesc().copyWith(fontSize: 12)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: 0.87,
              minHeight: 8,
              backgroundColor: ArenaTokens.inset,
              valueColor: const AlwaysStoppedAnimation(ArenaTokens.primary),
            ),
          ),
        ],
      ),
    );
  }
}
