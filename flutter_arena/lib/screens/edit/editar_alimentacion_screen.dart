import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/onboarding_shared.dart';

class EditarAlimentacionScreen extends ConsumerWidget {
  const EditarAlimentacionScreen({super.key});

  static const _allergies = [
    IconCardData(value: 'Lactosa', label: 'Lactosa', icon: LucideIcons.milk),
    IconCardData(value: 'Gluten', label: 'Gluten', icon: LucideIcons.wheat),
    IconCardData(value: 'Frutos secos', label: 'Frutos secos', icon: LucideIcons.circle),
    IconCardData(value: 'Mariscos', label: 'Mariscos', icon: LucideIcons.fish),
    IconCardData(value: 'Vegetariano', label: 'Vegetariano', icon: LucideIcons.leaf),
    IconCardData(value: 'Vegano', label: 'Vegano', icon: LucideIcons.sprout),
    IconCardData(value: 'Ninguna', label: 'Ninguna', icon: LucideIcons.shieldCheck),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    void toggle(String v) {
      final list = [...draft.allergies];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(allergies: list));
    }

    return DetailScaffold(
      title: 'Alimentación',
      subtitle: 'Alergias y restricciones',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Notas para tu coach'),
          const SizedBox(height: 10),
          NoteInputCard(
            title: 'Notas',
            hint: 'Ej: prefiero comidas rápidas, no me gusta cocinar...',
            onChanged: (v) => notifier.update((d) => d.copyWith(notes: v)),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Alergias o restricciones'),
          const SizedBox(height: 12),
          for (var i = 0; i < _allergies.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: IconCard(
                  icon: _allergies[i].icon, label: _allergies[i].label,
                  selected: draft.allergies.contains(_allergies[i].value),
                  onTap: () => toggle(_allergies[i].value),
                  height: 92, iconSize: 24, radius: 16,
                )),
                const SizedBox(width: 10),
                Expanded(child: i + 1 < _allergies.length
                  ? IconCard(
                      icon: _allergies[i + 1].icon, label: _allergies[i + 1].label,
                      selected: draft.allergies.contains(_allergies[i + 1].value),
                      onTap: () => toggle(_allergies[i + 1].value),
                      height: 92, iconSize: 24, radius: 16,
                    )
                  : const SizedBox()),
              ],
            ),
            const SizedBox(height: 10),
          ],
          OtrosBar(
            selected: draft.allergies.contains('Otros'),
            onTap: () => toggle('Otros'),
          ),
          if (draft.allergies.contains('Otros')) ...[
            const SizedBox(height: 10),
            TextInputCard(
              hint: 'Escribí tu restricción',
              maxLines: 3,
              onChanged: (v) => notifier.update((d) => d.copyWith(allergiesNote: v)),
            ),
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
