import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';

/// Header común para las pantallas del shell: greeting + streak pill + avatar.
class HomeHeader extends StatelessWidget {
  final String greeting;
  final String name;
  final int streak;
  final String avatarInitial;
  final VoidCallback? onAvatarTap;
  final Widget? trailingExtra;

  const HomeHeader({
    super.key,
    required this.greeting,
    required this.name,
    this.streak = 0,
    this.avatarInitial = 'A',
    this.onAvatarTap,
    this.trailingExtra,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                const SizedBox(height: 2),
                Text(name, style: ArenaText.cardTitle(size: 19)),
              ],
            ),
          ),
          if (trailingExtra != null) ...[trailingExtra!, const SizedBox(width: 8)],
          if (streak > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ArenaTokens.ocreTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.flame, size: 15, color: ArenaTokens.ocre),
                  const SizedBox(width: 4),
                  Text(
                    '$streak',
                    style: ArenaText.cardTitle(size: 13, color: ArenaTokens.ocre),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          GestureDetector(
            onTap: onAvatarTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: ArenaTokens.carbon,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                avatarInitial,
                style: ArenaText.cardTitle(size: 13, color: ArenaTokens.surface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card pequeña "Coach band" usada en varios screens.
class CoachBand extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final Color? stroke;

  const CoachBand({
    super.key,
    required this.message,
    this.icon = LucideIcons.zap,
    this.tint = ArenaTokens.primaryTint,
    this.iconColor = ArenaTokens.primaryPress,
    this.stroke,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(14),
        border: stroke != null ? Border.all(color: stroke!) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: ArenaText.subtitle(color: ArenaTokens.ink)
                  .copyWith(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card genérico — usado para muchas secciones.
class ArenaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? fill;
  final Color? stroke;
  final List<BoxShadow>? shadow;

  const ArenaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
    this.fill,
    this.stroke,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill ?? ArenaTokens.surface,
        border: Border.all(color: stroke ?? ArenaTokens.border),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow,
      ),
      child: child,
    );
  }
}
