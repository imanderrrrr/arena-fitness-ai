import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

class PlanErrorScreen extends ConsumerWidget {
  const PlanErrorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 34),
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                border: Border.all(color: ArenaTokens.border),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14221C16),
                    blurRadius: 36,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon badge: outer orange-tint ring + inner dark circle
                  Container(
                    width: 112,
                    height: 112,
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
                        shape: BoxShape.circle,
                        color: ArenaTokens.carbon,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x1216203A),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.cloudOff,
                        size: 34,
                        color: ArenaTokens.surface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No pudimos armar tu plan',
                    textAlign: TextAlign.center,
                    style: ArenaText.h1().copyWith(fontSize: 25, height: 1.1),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Parece un problema de conexión. Tranqui — tus respuestas están guardadas, no las perdiste.',
                    textAlign: TextAlign.center,
                    style: ArenaText.subtitle(),
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Reintentar',
                    onPressed: () => context.go('/onboarding/loading'),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => context.go('/onboarding/step4'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.arrowLeft, size: 15, color: ArenaTokens.carbon),
                        const SizedBox(width: 6),
                        Text(
                          'Volver a mis datos',
                          style: ArenaText.cardTitle(size: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
