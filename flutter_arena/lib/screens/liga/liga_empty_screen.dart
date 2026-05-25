import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class LigaEmptyScreen extends StatelessWidget {
  const LigaEmptyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Liga',
      subtitle: 'Compita con amigos',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 30),
          Center(
            child: Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                color: ArenaTokens.primaryTint,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.primary, width: 1.5),
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.trophy, size: 56, color: ArenaTokens.primaryPress),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Tu liga, vacía por ahora',
            textAlign: TextAlign.center,
            style: ArenaText.h1().copyWith(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            'Sumá amigos y peleen entrenos, puntos y constancia.\nMás divertido que entrenar solo.',
            textAlign: TextAlign.center,
            style: ArenaText.subtitle(),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (final h in const [
                  ('Tabla semanal', 'Sumás puntos por cada entreno'),
                  ('Retos del coach', 'Bonus por completar el plan'),
                  ('Chat privado', 'Solo con tu liga'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.checkCircle, size: 20, color: ArenaTokens.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(h.$1, style: ArenaText.cardTitle(size: 14)),
                              const SizedBox(height: 2),
                              Text(h.$2, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const CoachBand(
            icon: LucideIcons.users,
            message: 'Con 1 amigo ya es liga. Le mandás el link y listo.',
          ),
        ],
      ),
      actions: [
        AppButton(label: 'Invitar amigos', onPressed: () => context.push('/liga/invitar')),
        const AppButton(label: 'Unirme a una liga', variant: AppButtonVariant.surface),
      ],
    );
  }
}
