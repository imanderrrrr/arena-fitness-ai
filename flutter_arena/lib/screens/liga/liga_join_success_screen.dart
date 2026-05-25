import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Pantalla mostrada después de aceptar una invitación a una liga.
/// Match 1:1 con el diseño Pencil `qU5Iw`.
class LigaJoinSuccessScreen extends StatelessWidget {
  const LigaJoinSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: () => context.canPop() ? context.pop() : context.go('/home')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: const [
                    _SuccessHero(),
                    SizedBox(height: 12),
                    _WhatToExpect(),
                    SizedBox(height: 12),
                    _ParticipantsPreview(),
                    SizedBox(height: 12),
                    _CoachCard(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
              child: Column(
                children: [
                  AppButton(
                    label: 'Ver mi liga',
                    leading: const Icon(LucideIcons.arrowRight, size: 18, color: Colors.white),
                    onPressed: () => context.go('/home'),
                  ),
                  const SizedBox(height: 9),
                  AppButton(
                    label: 'Ir al inicio',
                    variant: AppButtonVariant.surface,
                    onPressed: () => context.go('/home'),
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

// ─── Header ──────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onBack;
  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border),
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.chevronLeft, size: 18, color: ArenaTokens.textSec),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: ArenaTokens.ocreTint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.checkCircle, size: 13, color: ArenaTokens.ocre),
                const SizedBox(width: 6),
                Text(
                  'INVITACIÓN ACEPTADA',
                  style: ArenaText.eyebrow(color: ArenaTokens.ocre).copyWith(
                    fontSize: 10, letterSpacing: 0.4, fontWeight: FontWeight.w900,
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

// ─── Success Hero ────────────────────────────────────────────

class _SuccessHero extends StatelessWidget {
  const _SuccessHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Success badge
          Center(
            child: Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFE1F0E6),
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.success, width: 1.5),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Podium silhouettes (bottom)
                  Positioned(
                    bottom: 14,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 9, height: 7,
                          decoration: BoxDecoration(
                            color: ArenaTokens.success.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 9, height: 12,
                          decoration: BoxDecoration(
                            color: ArenaTokens.success.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 9, height: 16,
                          decoration: BoxDecoration(
                            color: ArenaTokens.success.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Check (top)
                  const Positioned(
                    top: 13,
                    child: Icon(LucideIcons.check, size: 34, color: ArenaTokens.success),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '¡Ya estás dentro!',
            style: ArenaText.h1().copyWith(fontSize: 28, height: 1.1),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            'Ahora competís con Ander por constancia, puntos y retos semanales.',
            style: ArenaText.subtitle().copyWith(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            'La semana ya empezó. Sumá puntos desde tu próximo entreno.',
            style: ArenaText.subtitle(color: ArenaTokens.ocre)
                .copyWith(fontSize: 12, fontWeight: FontWeight.w700, height: 1.25),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── What to Expect ──────────────────────────────────────────

class _WhatToExpect extends StatelessWidget {
  const _WhatToExpect();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Qué vas a encontrar', style: ArenaText.cardTitle(size: 15)),
          const SizedBox(height: 11),
          Row(
            children: const [
              Expanded(
                child: _PointTile(
                  icon: LucideIcons.dumbbell,
                  label: 'Puntos por entrenar',
                  bg: ArenaTokens.primaryTint,
                  iconColor: ArenaTokens.primary,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _PointTile(
                  icon: LucideIcons.flame,
                  label: 'Racha semanal',
                  bg: ArenaTokens.ocreTint,
                  iconColor: ArenaTokens.ocre,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _PointTile(
                  icon: LucideIcons.target,
                  label: 'Reto compartido',
                  bg: Color(0xFFE1F0E6),
                  iconColor: ArenaTokens.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            'Sumás entrenando, manteniendo tu racha y completando retos.',
            style: ArenaText.subtitle().copyWith(fontSize: 12, fontWeight: FontWeight.w600, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _PointTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color iconColor;
  const _PointTile({
    required this.icon,
    required this.label,
    required this.bg,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(height: 5),
          Text(
            label,
            style: ArenaText.cardTitle(size: 10.5).copyWith(fontWeight: FontWeight.w800, height: 1.1),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Participants Preview ────────────────────────────────────

class _ParticipantsPreview extends StatelessWidget {
  const _ParticipantsPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ya son 2 en esta liga', style: ArenaText.cardTitle(size: 15)),
              Text('Semana 1',
                  style: ArenaText.eyebrow(color: ArenaTokens.textFaint)
                      .copyWith(fontSize: 11, letterSpacing: 0, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          const _ParticipantRow(
            initial: 'A',
            label: 'Ander · Anfitrión',
            avatarBg: ArenaTokens.ocreTint,
            avatarFg: ArenaTokens.ocre,
          ),
          const SizedBox(height: 8),
          const _ParticipantRow(
            initial: 'V',
            label: 'Vos · Te acabás de unir',
            avatarBg: ArenaTokens.primaryTint,
            avatarFg: ArenaTokens.primary,
          ),
          const SizedBox(height: 10),
          Text(
            'La competencia arranca entre ustedes esta semana.',
            style: ArenaText.subtitle().copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.25),
          ),
        ],
      ),
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  final String initial;
  final String label;
  final Color avatarBg;
  final Color avatarFg;
  const _ParticipantRow({
    required this.initial,
    required this.label,
    required this.avatarBg,
    required this.avatarFg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ArenaTokens.bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(color: avatarBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: ArenaText.cardTitle(size: 11, color: avatarFg)
                  .copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 9),
          Text(label, style: ArenaText.cardTitle(size: 13)),
        ],
      ),
    );
  }
}

// ─── Coach Card ──────────────────────────────────────────────

class _CoachCard extends StatelessWidget {
  const _CoachCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.primaryTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: ArenaTokens.primary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'COACH',
              style: ArenaText.eyebrow(color: Colors.white)
                  .copyWith(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'La idea no es compararse de más. Es tener una razón extra para aparecer.',
            style: ArenaText.subtitle(color: ArenaTokens.ink)
                .copyWith(fontSize: 13, fontWeight: FontWeight.w700, height: 1.35),
          ),
          const SizedBox(height: 7),
          Text(
            'Competir con amigos ayuda más de lo que parece.',
            style: ArenaText.subtitle().copyWith(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.25),
          ),
        ],
      ),
    );
  }
}
