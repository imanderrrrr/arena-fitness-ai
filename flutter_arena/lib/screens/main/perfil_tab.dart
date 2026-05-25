import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/auth_providers.dart';
import '../../providers/profile_providers.dart';
import '../../theme.dart';
import '../../widgets/home_header.dart';

class PerfilTab extends ConsumerWidget {
  const PerfilTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final name = profile?.nickname ?? profile?.fullName ?? 'Ander';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HomeHeader(
          greeting: 'Perfil',
          name: name,
          trailingExtra: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.settings, size: 18, color: ArenaTokens.carbon),
          ),
        ),
        // Identity card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: ArenaCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: const BoxDecoration(
                    color: ArenaTokens.carbon,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    name.substring(0, 1).toUpperCase(),
                    style: ArenaText.h1(color: ArenaTokens.surface).copyWith(fontSize: 22),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile?.fullName ?? name, style: ArenaText.cardTitle(size: 16)),
                      const SizedBox(height: 2),
                      Text(user?.email ?? '', style: ArenaText.subtitle().copyWith(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Plan
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: ArenaCard(
            fill: ArenaTokens.carbon,
            stroke: ArenaTokens.carbon,
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: ArenaTokens.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(LucideIcons.sparkles, size: 22, color: ArenaTokens.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Plan Arena Free',
                          style: ArenaText.cardTitle(size: 15, color: ArenaTokens.surface)),
                      const SizedBox(height: 2),
                      Text('Sin coach IA premium',
                          style: ArenaText.subtitle(color: const Color(0xFFA39B8B))
                              .copyWith(fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ArenaTokens.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('Mejorar', style: ArenaText.cardTitle(size: 12, color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
        // Coach band
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: CoachBand(
            icon: LucideIcons.messageCircle,
            message: 'Tus datos son tuyos. Cambialos cuando quieras desde acá.',
          ),
        ),
        // Datos
        _Section(
          title: 'Tus datos',
          items: const [
            (LucideIcons.user, 'Sobre vos', 'Edad, peso, altura, actividad'),
            (LucideIcons.heart, 'Cuidado personal', 'Lesiones y salud'),
            (LucideIcons.apple, 'Alimentación', 'Alergias y restricciones'),
            (LucideIcons.target, 'Entrenamiento y coach', 'Objetivo, días, tono'),
          ],
        ),
        // App / cuenta
        _Section(
          title: 'App y cuenta',
          items: const [
            (LucideIcons.bell, 'Notificaciones', null),
            (LucideIcons.shield, 'Privacidad y datos', null),
            (LucideIcons.helpCircle, 'Ayuda', null),
            (LucideIcons.logOut, 'Cerrar sesión', null),
          ],
        ),
        // Versión
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            child: Text('Arena v0.1.0', style: ArenaText.subtitle().copyWith(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}

class _Section extends ConsumerWidget {
  final String title;
  final List<(IconData, String, String?)> items;
  const _Section({required this.title, required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(title, style: ArenaText.cardTitle(size: 14)),
          ),
          ArenaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final label = items[i].$2;
                      if (label == 'Cerrar sesión') {
                        ref.read(signInControllerProvider.notifier).signOut();
                      } else if (label == 'Sobre vos') {
                        context.push('/perfil/sobre-vos');
                      } else if (label == 'Cuidado personal') {
                        context.push('/perfil/cuidado');
                      } else if (label == 'Alimentación') {
                        context.push('/perfil/alimentacion');
                      } else if (label == 'Entrenamiento y coach') {
                        context.push('/perfil/coach');
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: ArenaTokens.inset,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              items[i].$1,
                              size: 18,
                              color: items[i].$2 == 'Cerrar sesión'
                                  ? ArenaTokens.danger
                                  : ArenaTokens.carbon,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  items[i].$2,
                                  style: ArenaText.cardTitle(
                                    size: 14,
                                    color: items[i].$2 == 'Cerrar sesión'
                                        ? ArenaTokens.danger
                                        : ArenaTokens.ink,
                                  ),
                                ),
                                if (items[i].$3 != null) ...[
                                  const SizedBox(height: 2),
                                  Text(items[i].$3!, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                                ],
                              ],
                            ),
                          ),
                          const Icon(LucideIcons.chevronRight, size: 18, color: ArenaTokens.textFaint),
                        ],
                      ),
                    ),
                  ),
                  if (i < items.length - 1) Container(height: 1, color: ArenaTokens.inset),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
