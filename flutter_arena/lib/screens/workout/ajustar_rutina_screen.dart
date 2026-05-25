import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';
import '../../widgets/onboarding_shared.dart';

class AjustarRutinaScreen extends StatelessWidget {
  const AjustarRutinaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Ajustar mi rutina',
      subtitle: 'Cambios desde la próxima semana',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CoachBand(
            icon: LucideIcons.sparkles,
            message: 'Pequeños cambios suelen mejorar más que rehacer todo. Empezá por uno.',
          ),
          const SizedBox(height: 18),
          DetailSection(
            title: 'Frecuencia',
            child: const DaysSelector(value: 4, onChanged: _noop),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Lugar',
            child: Row(
              children: [
                for (final p in const ['Casa', 'Gimnasio', 'Ambos']) ...[
                  Expanded(
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        color: p == 'Gimnasio' ? ArenaTokens.primaryTint : ArenaTokens.surface,
                        border: Border.all(color: p == 'Gimnasio' ? ArenaTokens.primary : ArenaTokens.border, width: p == 'Gimnasio' ? 1.5 : 1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(p, style: ArenaText.cardTitle(size: 14)),
                    ),
                  ),
                  if (p != 'Ambos') const SizedBox(width: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Intensidad',
            child: Column(
              children: [
                for (final s in const ['Suave (-15%)', 'Como está', 'Más intenso (+15%)'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: s == 'Como está' ? ArenaTokens.primaryTint : ArenaTokens.surface,
                        border: Border.all(color: s == 'Como está' ? ArenaTokens.primary : ArenaTokens.border, width: s == 'Como está' ? 1.5 : 1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: s == 'Como está' ? ArenaTokens.primary : Colors.transparent,
                              border: Border.all(color: s == 'Como está' ? ArenaTokens.primary : ArenaTokens.border, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: s == 'Como está' ? const Icon(LucideIcons.check, size: 14, color: Colors.white) : null,
                          ),
                          const SizedBox(width: 12),
                          Text(s, style: ArenaText.cardTitle(size: 15)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Duración por sesión',
            child: Row(
              children: [
                for (final d in const ['30 min', '45 min', '60 min']) ...[
                  Expanded(
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: d == '45 min' ? ArenaTokens.primary : ArenaTokens.surface,
                        border: d == '45 min' ? null : Border.all(color: ArenaTokens.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(d, style: ArenaText.cardTitle(size: 14, color: d == '45 min' ? Colors.white : ArenaTokens.ink)),
                    ),
                  ),
                  if (d != '60 min') const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Enfoque',
            child: Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (final t in const ['Fuerza', 'Hipertrofia', 'Resistencia', 'Movilidad', 'Equilibrio'])
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: t == 'Hipertrofia' ? ArenaTokens.primaryTint : Colors.transparent,
                      border: Border.all(color: t == 'Hipertrofia' ? ArenaTokens.primary : ArenaTokens.border),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(t, style: ArenaText.cardTitle(size: 13)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Nota para tu coach',
            child: const TextInputCard(
              hint: 'Ej: quiero más cardio y menos peso pesado',
              maxLines: 3,
            ),
          ),
        ],
      ),
      actions: const [
        AppButton(label: 'Guardar cambios'),
        AppButton(label: 'Cancelar', variant: AppButtonVariant.ghost),
      ],
    );
  }

  static void _noop(int v) {}
}
