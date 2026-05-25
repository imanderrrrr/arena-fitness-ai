import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/onboarding_shared.dart';

class EditarEntrenamientoCoachScreen extends ConsumerWidget {
  const EditarEntrenamientoCoachScreen({super.key});

  static const _goals = [
    IconCardData(value: 'Bajar grasa', label: 'Bajar grasa', icon: LucideIcons.flame),
    IconCardData(value: 'Ganar músculo', label: 'Ganar músculo', icon: LucideIcons.dumbbell),
    IconCardData(value: 'Mantenerme', label: 'Mantenerme', icon: LucideIcons.shield),
    IconCardData(value: 'Mejorar resistencia', label: 'Mejorar resistencia', icon: LucideIcons.zap),
    IconCardData(value: 'Volver al ejercicio', label: 'Volver al ejercicio', icon: LucideIcons.rotateCcw),
    IconCardData(value: 'Otros', label: 'Otros', icon: LucideIcons.pencil),
  ];

  static const _places = [
    IconCardData(value: 'Casa', label: 'Casa', icon: LucideIcons.home),
    IconCardData(value: 'Gimnasio', label: 'Gimnasio', icon: LucideIcons.dumbbell),
    IconCardData(value: 'Ambos', label: 'Ambos', icon: LucideIcons.repeat),
  ];

  static const _tones = [
    IconCardData(value: 'Directo y exigente', label: 'Directo y exigente', icon: LucideIcons.zap),
    IconCardData(value: 'Amigable y tranquilo', label: 'Amigable y tranquilo', icon: LucideIcons.smile),
    IconCardData(value: 'Con humor', label: 'Con humor', icon: LucideIcons.laugh),
    IconCardData(value: 'Como entrenador serio', label: 'Como entrenador serio', icon: LucideIcons.timer),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    return DetailScaffold(
      title: 'Entrenamiento y coach',
      subtitle: 'Personalizá cómo te acompaña',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('¿Cómo querés que te llame?'),
          const SizedBox(height: 8),
          TextInputCard(
            hint: 'Ej: Ander, bro, campeón...',
            onChanged: (v) => notifier.update((d) => d.copyWith(nickname: v)),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Tu objetivo principal'),
          const SizedBox(height: 12),
          for (var i = 0; i < _goals.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: IconCard(
                  icon: _goals[i].icon, label: _goals[i].label,
                  selected: draft.goal == _goals[i].value,
                  onTap: () => notifier.update((d) => d.copyWith(goal: _goals[i].value)),
                  height: 104, iconSize: 28, radius: 18,
                )),
                const SizedBox(width: 10),
                Expanded(child: IconCard(
                  icon: _goals[i + 1].icon, label: _goals[i + 1].label,
                  selected: draft.goal == _goals[i + 1].value,
                  onTap: () => notifier.update((d) => d.copyWith(goal: _goals[i + 1].value)),
                  height: 104, iconSize: 28, radius: 18,
                )),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (draft.goal == 'Otros') ...[
            const SizedBox(height: 4),
            TextInputCard(
              hint: 'Escribí tu objetivo',
              maxLines: 3,
              onChanged: (v) => notifier.update((d) => d.copyWith(goalNote: v)),
            ),
          ],
          const SizedBox(height: 22),
          const SectionLabel('¿Dónde vas a entrenar?'),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < _places.length; i++) ...[
                Expanded(child: IconCard(
                  icon: _places[i].icon, label: _places[i].label,
                  selected: draft.place == _places[i].value,
                  onTap: () => notifier.update((d) => d.copyWith(place: _places[i].value)),
                  height: 82, iconSize: 23, radius: 16,
                )),
                if (i < _places.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 22),
          const SectionLabel('Días por semana'),
          const SizedBox(height: 10),
          DaysSelector(
            value: draft.daysPerWeek,
            onChanged: (v) => notifier.update((d) => d.copyWith(daysPerWeek: v)),
          ),
          const SizedBox(height: 22),
          const SectionLabel('¿Cómo querés que te motive?'),
          const SizedBox(height: 12),
          for (var i = 0; i < _tones.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: IconCard(
                  icon: _tones[i].icon, label: _tones[i].label,
                  selected: draft.coachTone == _tones[i].value,
                  onTap: () => notifier.update((d) => d.copyWith(coachTone: _tones[i].value)),
                  height: 92, iconSize: 24, radius: 16,
                )),
                const SizedBox(width: 10),
                Expanded(child: IconCard(
                  icon: _tones[i + 1].icon, label: _tones[i + 1].label,
                  selected: draft.coachTone == _tones[i + 1].value,
                  onTap: () => notifier.update((d) => d.copyWith(coachTone: _tones[i + 1].value)),
                  height: 92, iconSize: 24, radius: 16,
                )),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
      actions: const [
        AppButton(label: 'Guardar'),
        AppButton(label: 'Cancelar', variant: AppButtonVariant.ghost),
      ],
    );
  }
}
