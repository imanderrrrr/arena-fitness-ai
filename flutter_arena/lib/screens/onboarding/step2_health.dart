import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/action_bar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/onboarding_shared.dart';

class OnboardingStep2Screen extends ConsumerStatefulWidget {
  const OnboardingStep2Screen({super.key});

  @override
  ConsumerState<OnboardingStep2Screen> createState() => _OnboardingStep2ScreenState();
}

class _OnboardingStep2ScreenState extends ConsumerState<OnboardingStep2Screen> {
  late final TextEditingController _injuryNote;
  late final TextEditingController _healthNote;

  // Grid de lesiones (2 columnas, 3 filas + Otros).
  static const _injuries = [
    IconCardData(value: 'Rodilla', label: 'Rodilla', icon: LucideIcons.circle),
    IconCardData(value: 'Espalda baja', label: 'Espalda baja', icon: LucideIcons.activity),
    IconCardData(value: 'Hombro', label: 'Hombro', icon: LucideIcons.dumbbell),
    IconCardData(value: 'Muñeca', label: 'Muñeca', icon: LucideIcons.hand),
    IconCardData(value: 'Tobillo', label: 'Tobillo', icon: LucideIcons.footprints),
    IconCardData(value: 'Ninguna', label: 'Ninguna', icon: LucideIcons.shieldCheck),
  ];

  static const _healthOptions = [
    'Problema cardíaco',
    'Hipertensión',
    'Diabetes',
    'Embarazo',
    'Cirugía reciente',
    'Otros',
  ];

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingDraftProvider);
    _injuryNote = TextEditingController(text: draft.injuriesNote ?? '');
    _healthNote = TextEditingController(text: draft.healthNote ?? '');
  }

  @override
  void dispose() {
    _injuryNote.dispose();
    _healthNote.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    bool isInjurySelected(String v) => draft.injuries.contains(v);
    void toggleInjury(String v) {
      final list = [...draft.injuries];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(injuries: list));
    }

    bool isHealthChecked(String v) => draft.healthFlags.contains(v);
    void toggleHealth(String v) {
      final list = [...draft.healthFlags];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(healthFlags: list));
    }

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: TopBar(progress: 2 / 4, onBack: () => context.pop()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ScreenTitle(
                      title: 'Salud y alimentación',
                      subtitle: 'Esto es solo por tu seguridad.',
                    ),
                    const SizedBox(height: 18),
                    // Injury grid
                    const SectionLabel('¿Alguna lesión o molestia?'),
                    const SizedBox(height: 12),
                    _InjuryGrid(
                      options: _injuries,
                      isSelected: isInjurySelected,
                      onToggle: toggleInjury,
                    ),
                    const SizedBox(height: 10),
                    OtrosBar(
                      selected: isInjurySelected('Otros'),
                      onTap: () => toggleInjury('Otros'),
                    ),
                    if (isInjurySelected('Otros')) ...[
                      const SizedBox(height: 10),
                      TextInputCard(
                        hint: 'Escribí tu lesión o molestia',
                        controller: _injuryNote,
                        maxLines: 3,
                        onChanged: (v) => notifier.update((d) => d.copyWith(injuriesNote: v)),
                      ),
                    ],
                    const SizedBox(height: 22),
                    // Health checklist
                    const SectionLabel('Chequeo de salud'),
                    const SizedBox(height: 12),
                    CheckListCard(rows: [
                      for (final opt in _healthOptions)
                        CheckRow(
                          label: opt,
                          checked: isHealthChecked(opt),
                          onTap: () => toggleHealth(opt),
                        ),
                    ]),
                    if (isHealthChecked('Otros')) ...[
                      const SizedBox(height: 10),
                      TextInputCard(
                        hint: 'Escribí otro dato de salud',
                        controller: _healthNote,
                        maxLines: 3,
                        onChanged: (v) => notifier.update((d) => d.copyWith(healthNote: v)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ActionBar(children: [
              AppButton(
                label: 'Continuar',
                onPressed: () => context.go('/onboarding/step3'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _InjuryGrid extends StatelessWidget {
  final List<IconCardData<String>> options;
  final bool Function(String) isSelected;
  final void Function(String) onToggle;

  const _InjuryGrid({
    required this.options,
    required this.isSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < options.length; i += 2) {
      final left = options[i];
      final right = i + 1 < options.length ? options[i + 1] : null;
      rows.add(Row(
        children: [
          Expanded(
            child: IconCard(
              icon: left.icon,
              label: left.label,
              selected: isSelected(left.value),
              onTap: () => onToggle(left.value),
              height: 74,
              iconSize: 21,
              radius: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: right != null
                ? IconCard(
                    icon: right.icon,
                    label: right.label,
                    selected: isSelected(right.value),
                    onTap: () => onToggle(right.value),
                    height: 74,
                    iconSize: 21,
                    radius: 16,
                  )
                : const SizedBox(),
          ),
        ],
      ));
      if (i + 2 < options.length) rows.add(const SizedBox(height: 10));
    }
    return Column(children: rows);
  }
}
