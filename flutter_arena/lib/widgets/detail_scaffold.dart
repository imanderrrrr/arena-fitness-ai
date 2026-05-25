import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';

/// Scaffold común para pantallas detalle: back button + título + body scrollable
/// + footer opcional sticky con botones de acción.
class DetailScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions; // Footer sticky
  final IconData? trailingIcon;
  final VoidCallback? onTrailingTap;
  final EdgeInsets? bodyPadding;
  /// Cuando true, el botón trailing aparece "lleno" (fondo carbon, icono
  /// claro) — útil para señalar que está activado (ej: receta guardada).
  final bool trailingActive;

  const DetailScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions,
    this.trailingIcon,
    this.onTrailingTap,
    this.bodyPadding,
    this.trailingActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: ArenaTokens.carbon,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(LucideIcons.arrowLeft, size: 18, color: ArenaTokens.surface),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: ArenaText.h1().copyWith(fontSize: 20)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                  if (trailingIcon != null)
                    GestureDetector(
                      onTap: onTrailingTap,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: trailingActive
                              ? ArenaTokens.carbon
                              : ArenaTokens.surface,
                          border: Border.all(
                            color: trailingActive
                                ? ArenaTokens.carbon
                                : ArenaTokens.border,
                          ),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          trailingIcon,
                          size: 18,
                          color: trailingActive
                              ? ArenaTokens.surface
                              : ArenaTokens.carbon,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: bodyPadding ?? const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: body,
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                color: ArenaTokens.bg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < actions!.length; i++) ...[
                      actions![i],
                      if (i < actions!.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sección con título + body. Usada en muchas detail screens.
class DetailSection extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const DetailSection({super.key, required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: ArenaText.cardTitle(size: 14)),
              if (trailing != null) trailing!,
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// Tarjeta tipo lista con icono + título + subtítulo + chevron.
class ListRowCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback? onTap;
  final Color? iconBg;
  final Color? iconColor;
  final bool danger;

  const ListRowCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.onTap,
    this.iconBg,
    this.iconColor,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          border: Border.all(color: ArenaTokens.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: iconBg ?? ArenaTokens.inset,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 18,
                color: iconColor ?? (danger ? ArenaTokens.danger : ArenaTokens.carbon),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ArenaText.cardTitle(size: 14, color: danger ? ArenaTokens.danger : ArenaTokens.ink)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(trailingText!, style: ArenaText.cardTitle(size: 13, color: ArenaTokens.textSec)),
            ],
            const SizedBox(width: 4),
            const Icon(LucideIcons.chevronRight, size: 18, color: ArenaTokens.textFaint),
          ],
        ),
      ),
    );
  }
}
