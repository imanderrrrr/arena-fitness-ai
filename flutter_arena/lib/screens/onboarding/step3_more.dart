import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/action_bar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/onboarding_shared.dart';

class OnboardingStep3Screen extends ConsumerStatefulWidget {
  const OnboardingStep3Screen({super.key});

  @override
  ConsumerState<OnboardingStep3Screen> createState() => _OnboardingStep3ScreenState();
}

class _OnboardingStep3ScreenState extends ConsumerState<OnboardingStep3Screen> {
  late final TextEditingController _notes;
  late final TextEditingController _allergyNote;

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
  void initState() {
    super.initState();
    final draft = ref.read(onboardingDraftProvider);
    _notes = TextEditingController(text: draft.notes ?? '');
    _allergyNote = TextEditingController(text: draft.allergiesNote ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    _allergyNote.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    bool isSel(String v) => draft.allergies.contains(v);
    void toggle(String v) {
      final list = [...draft.allergies];
      list.contains(v) ? list.remove(v) : list.add(v);
      notifier.update((d) => d.copyWith(allergies: list));
    }

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: TopBar(progress: 3 / 4, onBack: () => context.pop()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ScreenTitle(
                      title: 'Salud y alimentación',
                      subtitle: 'Ajustamos el plan a tus necesidades.',
                    ),
                    const SizedBox(height: 18),
                    // More details section with internal sub-title
                    Text('Contame más', style: ArenaText.label()),
                    const SizedBox(height: 4),
                    Text(
                      'Cualquier cosa relevante — la IA la va a leer.',
                      style: ArenaText.subtitle(),
                    ),
                    const SizedBox(height: 12),
                    NoteInputCard(
                      title: 'Notas para tu coach',
                      hint: 'Ej: tuve cirugía de menisco hace un año, ya recuperada...',
                      controller: _notes,
                      onChanged: (v) => notifier.update((d) => d.copyWith(notes: v)),
                    ),
                    const SizedBox(height: 22),
                    // Allergies
                    const SectionLabel('Alergias o restricciones'),
                    const SizedBox(height: 12),
                    _AllergyGrid(
                      options: _allergies,
                      isSelected: isSel,
                      onToggle: toggle,
                    ),
                    const SizedBox(height: 10),
                    OtrosBar(
                      selected: isSel('Otros'),
                      onTap: () => toggle('Otros'),
                    ),
                    if (isSel('Otros')) ...[
                      const SizedBox(height: 10),
                      TextInputCard(
                        hint: 'Escribí tu restricción',
                        controller: _allergyNote,
                        maxLines: 3,
                        onChanged: (v) => notifier.update((d) => d.copyWith(allergiesNote: v)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ActionBar(children: [
              AppButton(
                label: 'Continuar',
                onPressed: () => context.go('/onboarding/step4'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _AllergyGrid extends StatelessWidget {
  final List<IconCardData<String>> options;
  final bool Function(String) isSelected;
  final void Function(String) onToggle;

  const _AllergyGrid({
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
              height: 92,
              iconSize: 24,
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
                    height: 92,
                    iconSize: 24,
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
