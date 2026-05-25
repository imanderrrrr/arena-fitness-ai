import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/onboarding_shared.dart';

class EditarSobreVosScreen extends ConsumerWidget {
  const EditarSobreVosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    return DetailScaffold(
      title: 'Sobre vos',
      subtitle: 'Edad, peso, altura, actividad',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Sexo'),
          const SizedBox(height: 10),
          SegmentedToggle<String>(
            options: const [
              SegmentedToggleOption(value: 'Hombre', label: 'Hombre', icon: LucideIcons.user),
              SegmentedToggleOption(value: 'Mujer', label: 'Mujer', icon: LucideIcons.user),
            ],
            value: draft.sex,
            onChanged: (v) => notifier.update((d) => d.copyWith(sex: v)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ValueCard(
                  icon: LucideIcons.calendar,
                  label: 'Edad',
                  value: '${draft.age}',
                  onTap: () async {
                    final v = await showNumberEditSheet(context, title: 'Edad', initialValue: draft.age, min: 14, max: 90);
                    if (v != null) notifier.update((d) => d.copyWith(age: v.toInt()));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ValueCard(
                  icon: LucideIcons.scale,
                  label: 'Peso',
                  value: '${draft.weightKg.toStringAsFixed(draft.weightKg == draft.weightKg.toInt() ? 0 : 1)} kg',
                  onTap: () async {
                    final v = await showNumberEditSheet(context, title: 'Peso', initialValue: draft.weightKg, unit: 'kg', min: 30, max: 250, allowDecimal: true);
                    if (v != null) notifier.update((d) => d.copyWith(weightKg: v.toDouble()));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ValueCard(
                  icon: LucideIcons.ruler,
                  label: 'Altura',
                  value: '${draft.heightCm} cm',
                  onTap: () async {
                    final v = await showNumberEditSheet(context, title: 'Altura', initialValue: draft.heightCm, unit: 'cm', min: 120, max: 230);
                    if (v != null) notifier.update((d) => d.copyWith(heightCm: v.toInt()));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionLabel('Actividad diaria'),
          const SizedBox(height: 10),
          for (final (key, data) in const [
            ('sedentario', ActivityCardData(title: 'Sedentario', subtitle: 'Sentado casi todo el día.', icon: LucideIcons.laptop)),
            ('de_pie', ActivityCardData(title: 'De pie', subtitle: 'Parado o caminando.', icon: LucideIcons.footprints)),
            ('fisico', ActivityCardData(title: 'Trabajo físico', subtitle: 'Esfuerzo constante.', icon: LucideIcons.hammer)),
          ]) ...[
            ActivityCard(
              data: data,
              selected: draft.activity == key,
              onTap: () => notifier.update((d) => d.copyWith(activity: key)),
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
