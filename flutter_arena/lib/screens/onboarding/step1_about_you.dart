import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/action_bar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/onboarding_shared.dart';

class OnboardingStep1Screen extends ConsumerWidget {
  const OnboardingStep1Screen({super.key});

  static const _activities = [
    ActivityCardData(
      title: 'Sedentario',
      subtitle: 'Trabajo o estudio sentado casi todo el día.',
      icon: LucideIcons.laptop,
    ),
    ActivityCardData(
      title: 'De pie',
      subtitle: 'Buena parte del día parado o caminando — clases, ventas, mesero.',
      icon: LucideIcons.footprints,
    ),
    ActivityCardData(
      title: 'Trabajo físico',
      subtitle: 'Tu día implica esfuerzo físico constante — construcción, campo.',
      icon: LucideIcons.hammer,
    ),
  ];

  static const List<String> _activityKeys = ['sedentario', 'de_pie', 'fisico'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: TopBar(progress: 1 / 4, onBack: () => context.pop()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ScreenTitle(
                      title: 'Sobre vos',
                      subtitle: 'Con esto calculamos tus calorías.',
                    ),
                    const SizedBox(height: 18),
                    // Sexo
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
                    // Physical data (3-col)
                    Row(
                      children: [
                        Expanded(
                          child: ValueCard(
                            icon: LucideIcons.calendar,
                            label: 'Edad',
                            value: '${draft.age}',
                            onTap: () async {
                              final v = await showNumberEditSheet(
                                context,
                                title: 'Edad',
                                initialValue: draft.age,
                                min: 14,
                                max: 90,
                              );
                              if (v != null) notifier.update((d) => d.copyWith(age: v.toInt()));
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ValueCard(
                            icon: LucideIcons.scale,
                            label: 'Peso',
                            value: '${_fmt(draft.weightKg)} kg',
                            onTap: () async {
                              final v = await showNumberEditSheet(
                                context,
                                title: 'Peso',
                                initialValue: draft.weightKg,
                                unit: 'kg',
                                min: 30,
                                max: 250,
                                allowDecimal: true,
                              );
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
                              final v = await showNumberEditSheet(
                                context,
                                title: 'Altura',
                                initialValue: draft.heightCm,
                                unit: 'cm',
                                min: 120,
                                max: 230,
                              );
                              if (v != null) notifier.update((d) => d.copyWith(heightCm: v.toInt()));
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Actividad
                    const SectionLabel('Actividad diaria'),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _activities.length; i++) ...[
                      ActivityCard(
                        data: _activities[i],
                        selected: draft.activity == _activityKeys[i],
                        onTap: () => notifier.update((d) => d.copyWith(activity: _activityKeys[i])),
                      ),
                      if (i < _activities.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
            ActionBar(children: [
              AppButton(
                label: 'Continuar',
                onPressed: () => context.go('/onboarding/step2'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  static String _fmt(double v) =>
      v == v.toInt() ? v.toInt().toString() : v.toStringAsFixed(1);
}
