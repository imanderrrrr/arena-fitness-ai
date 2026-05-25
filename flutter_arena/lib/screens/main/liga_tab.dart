import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/profile_providers.dart';
import '../../theme.dart';
import '../../widgets/home_header.dart';

class LigaTab extends ConsumerWidget {
  const LigaTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final name = profile?.nickname ?? profile?.fullName?.split(' ').first ?? 'Ander';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HomeHeader(
          greeting: 'Tu liga',
          name: name,
          trailingExtra: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.userPlus, size: 18, color: ArenaTokens.carbon),
          ),
        ),
        // Hero — tu posición
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: ArenaCard(
            padding: const EdgeInsets.all(18),
            fill: ArenaTokens.carbon,
            stroke: ArenaTokens.carbon,
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TU POSICIÓN', style: ArenaText.eyebrow(color: const Color(0xFFE0B18D)).copyWith(fontSize: 11)),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('#2', style: ArenaText.h1(color: ArenaTokens.surface).copyWith(fontSize: 44, height: 1.0)),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text('de 5', style: ArenaText.subtitle(color: const Color(0xFFA39B8B)).copyWith(fontSize: 14)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: ArenaTokens.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: ArenaTokens.primary.withValues(alpha: 0.35)),
                      ),
                      child: Text('340 pts', style: ArenaText.cardTitle(size: 12, color: const Color(0xFFF4B292))),
                    ),
                  ],
                ),
                const Spacer(),
                const Icon(LucideIcons.trophy, size: 80, color: ArenaTokens.primary),
              ],
            ),
          ),
        ),
        // Tabla semanal
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ArenaCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Tabla semanal', style: ArenaText.cardTitle(size: 14)),
                    Text('Termina en 3 días', style: ArenaText.subtitle().copyWith(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),
                for (final r in const [
                  (1, 'Sofi', 410, false),
                  (2, 'Ander (vos)', 340, true),
                  (3, 'Lucas', 290, false),
                  (4, 'Mati', 180, false),
                  (5, 'Cami', 95, false),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: r.$4 ? ArenaTokens.primaryTint : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 20,
                            child: Text('${r.$1}',
                                style: ArenaText.cardTitle(size: 14, color: ArenaTokens.textSec)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                              color: r.$4 ? ArenaTokens.primary : ArenaTokens.inset,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              r.$2.substring(0, 1),
                              style: ArenaText.cardTitle(
                                size: 12,
                                color: r.$4 ? Colors.white : ArenaTokens.carbon,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(r.$2, style: ArenaText.cardTitle(size: 14))),
                          Text('${r.$3} pts', style: ArenaText.cardTitle(size: 14)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Reto semanal
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: CoachBand(
            icon: LucideIcons.target,
            message: 'Reto: termina 5 entrenos esta semana y suma +50 pts.',
          ),
        ),
        // Invitar amigos
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: ArenaCard(
            fill: ArenaTokens.primaryTint,
            stroke: ArenaTokens.primary,
            child: Row(
              children: [
                const Icon(LucideIcons.userPlus, size: 24, color: ArenaTokens.primaryPress),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Invitá más amigos', style: ArenaText.cardTitle(size: 14)),
                      const SizedBox(height: 2),
                      Text('Más gente, más competencia.',
                          style: ArenaText.subtitle().copyWith(fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, size: 18, color: ArenaTokens.primaryPress),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
