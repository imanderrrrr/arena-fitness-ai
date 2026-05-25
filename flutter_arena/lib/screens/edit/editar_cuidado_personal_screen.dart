import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/onboarding_shared.dart';

class EditarCuidadoPersonalScreen extends ConsumerWidget {
  const EditarCuidadoPersonalScreen({super.key});

  static const _injuries = [
    IconCardData(value: 'Rodilla', label: 'Rodilla', icon: LucideIcons.circle),
    IconCardData(value: 'Espalda baja', label: 'Espalda baja', icon: LucideIcons.activity),
    IconCardData(value: 'Hombro', label: 'Hombro', icon: LucideIcons.dumbbell),
    IconCardData(value: 'Muñeca', label: 'Muñeca', icon: LucideIcons.hand),
    IconCardData(value: 'Tobillo', label: 'Tobillo', icon: LucideIcons.footprints),
    IconCardData(value: 'Ninguna', label: 'Ninguna', icon: LucideIcons.shieldCheck),
  ];
  static const _health = ['Problema cardíaco', 'Hipertensión', 'Diabetes', 'Embarazo', 'Cirugía reciente', 'Otros'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    void toggleInjury(String v) {
      final list = [...draft.injuries];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(injuries: list));
    }

    void toggleHealth(String v) {
      final list = [...draft.healthFlags];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(healthFlags: list));
    }

    return DetailScaffold(
      title: 'Cuidado personal',
      subtitle: 'Esto cambia cómo el coach arma tu plan',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('¿Alguna lesión o molestia?'),
          const SizedBox(height: 12),
          for (var i = 0; i < _injuries.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: IconCard(
                  icon: _injuries[i].icon, label: _injuries[i].label,
                  selected: draft.injuries.contains(_injuries[i].value),
                  onTap: () => toggleInjury(_injuries[i].value),
                  height: 74, iconSize: 21, radius: 16,
                )),
                const SizedBox(width: 10),
                Expanded(child: i + 1 < _injuries.length
                  ? IconCard(
                      icon: _injuries[i + 1].icon, label: _injuries[i + 1].label,
                      selected: draft.injuries.contains(_injuries[i + 1].value),
                      onTap: () => toggleInjury(_injuries[i + 1].value),
                      height: 74, iconSize: 21, radius: 16,
                    )
                  : const SizedBox()),
              ],
            ),
            const SizedBox(height: 10),
          ],
          OtrosBar(
            selected: draft.injuries.contains('Otros'),
            onTap: () => toggleInjury('Otros'),
          ),
          if (draft.injuries.contains('Otros')) ...[
            const SizedBox(height: 10),
            TextInputCard(
              hint: 'Escribí tu lesión',
              maxLines: 3,
              onChanged: (v) => notifier.update((d) => d.copyWith(injuriesNote: v)),
            ),
          ],
          const SizedBox(height: 22),
          const SectionLabel('Chequeo de salud'),
          const SizedBox(height: 12),
          CheckListCard(rows: [
            for (final h in _health)
              CheckRow(
                label: h,
                checked: draft.healthFlags.contains(h),
                onTap: () => toggleHealth(h),
              ),
          ]),
          if (draft.healthFlags.contains('Otros')) ...[
            const SizedBox(height: 10),
            TextInputCard(
              hint: 'Otros datos de salud',
              maxLines: 3,
              onChanged: (v) => notifier.update((d) => d.copyWith(healthNote: v)),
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
