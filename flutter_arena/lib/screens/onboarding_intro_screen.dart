import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';
import '../widgets/app_button.dart';
import '../widgets/intro_widgets.dart';

class OnboardingIntroScreen extends StatelessWidget {
  const OnboardingIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            children: [
              const HeroBadge(),
              const SizedBox(height: 22),
              // Header
              Column(
                children: [
                  Text(
                    'Vamos a conocerte un poco',
                    textAlign: TextAlign.center,
                    style: ArenaText.h1().copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Necesitamos algunos datos sobre vos para crear un plan de entrenamiento y alimentación que sí se adapte a tu objetivo, tu rutina y tu realidad.',
                    textAlign: TextAlign.center,
                    style: ArenaText.subtitle(),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Info blocks
              const IntroInfoBlock(
                icon: LucideIcons.activity,
                title: 'Tu cuerpo y actividad',
                subtitle: 'Para calcular calorías y esfuerzo diario.',
              ),
              const SizedBox(height: 10),
              const IntroInfoBlock(
                icon: LucideIcons.shieldCheck,
                title: 'Tu salud y restricciones',
                subtitle: 'Para evitar recomendaciones que no te convienen.',
              ),
              const SizedBox(height: 10),
              const IntroInfoBlock(
                icon: LucideIcons.target,
                title: 'Tu objetivo y tu estilo',
                subtitle: 'Para crear un plan más personalizado.',
              ),
              const SizedBox(height: 22),
              const ReassuranceNote(
                text: 'Te va a tomar solo un momento. Podrás cambiar esto después.',
              ),
              const Spacer(),
              AppButton(
                label: 'Empezar',
                onPressed: () => context.go('/onboarding/step1'),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Volver',
                variant: AppButtonVariant.ghost,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
