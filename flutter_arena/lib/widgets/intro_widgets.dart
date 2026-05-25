// Widgets específicos del Intro screen ("Vamos a conocerte un poco").
// El Hero Badge, las cards informativas y la nota de reassurance.

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';

// ───────────────────────────────────────────────────────────────────
// HERO BADGE — 126x126 con anillos concéntricos + clipboard + spark
// ───────────────────────────────────────────────────────────────────
class HeroBadge extends StatelessWidget {
  const HeroBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 126,
      height: 126,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Anillo externo
          Container(
            width: 126,
            height: 126,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.carbon, width: 2),
              boxShadow: ArenaTokens.shadowHero,
            ),
          ),
          // Anillo interno (orange tint)
          Positioned(
            left: 18,
            top: 18,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ArenaTokens.primaryTint,
                border: Border.all(color: ArenaTokens.primary, width: 1),
              ),
            ),
          ),
          // Hero icon card (white square with clipboard)
          Positioned(
            left: 33,
            top: 33,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ArenaTokens.carbon, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12221C16),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.clipboardCheck,
                size: 31,
                color: ArenaTokens.primary,
              ),
            ),
          ),
          // Spark badge (dark circle with zap, top-right)
          Positioned(
            left: 86,
            top: 20,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ArenaTokens.carbon,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x591E1A16),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.zap,
                size: 18,
                color: ArenaTokens.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// INTRO INFO BLOCK — card con dark icon box + título + descripción + accent dot
// ───────────────────────────────────────────────────────────────────
class IntroInfoBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const IntroInfoBlock({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(ArenaTokens.rCard),
        boxShadow: ArenaTokens.shadowCardSoft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ArenaTokens.carbon,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: ArenaTokens.surface),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ArenaText.cardTitle()),
                const SizedBox(height: 4),
                Text(subtitle, style: ArenaText.cardDesc()),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: ArenaTokens.carbon,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// REASSURANCE NOTE — la card del fondo "Te va a tomar..."
// ───────────────────────────────────────────────────────────────────
class ReassuranceNote extends StatelessWidget {
  final String text;
  const ReassuranceNote({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ArenaTokens.inset,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(ArenaTokens.rCard),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: ArenaText.cardDesc(color: ArenaTokens.textSec).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
