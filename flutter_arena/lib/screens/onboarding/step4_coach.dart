import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/profile/profile_repository.dart';
import '../../providers/profile_providers.dart';
import '../../state/onboarding_draft.dart';
import '../../theme.dart';
import '../../widgets/action_bar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/onboarding_shared.dart';

class OnboardingStep4Screen extends ConsumerStatefulWidget {
  const OnboardingStep4Screen({super.key});

  @override
  ConsumerState<OnboardingStep4Screen> createState() => _OnboardingStep4ScreenState();
}

class _OnboardingStep4ScreenState extends ConsumerState<OnboardingStep4Screen> {
  late final TextEditingController _nickname;
  late final TextEditingController _goalNote;
  bool _submitting = false;

  static const _goals = [
    IconCardData(value: 'Bajar grasa', label: 'Bajar grasa', icon: LucideIcons.flame),
    IconCardData(value: 'Ganar músculo', label: 'Ganar músculo', icon: LucideIcons.dumbbell),
    IconCardData(value: 'Mantenerme', label: 'Mantenerme', icon: LucideIcons.shield),
    IconCardData(value: 'Mejorar resistencia', label: 'Mejorar resistencia', icon: LucideIcons.zap),
    IconCardData(value: 'Volver al ejercicio', label: 'Volver al ejercicio', icon: LucideIcons.rotateCcw),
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
  void initState() {
    super.initState();
    final draft = ref.read(onboardingDraftProvider);
    _nickname = TextEditingController(text: draft.nickname ?? '');
    _goalNote = TextEditingController(text: draft.goalNote ?? '');
  }

  @override
  void dispose() {
    _nickname.dispose();
    _goalNote.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final draft = ref.read(onboardingDraftProvider);
    final repo = ref.read(profileRepositoryProvider);
    setState(() => _submitting = true);
    try {
      // Persiste respuestas, NO completa onboarding todavía.
      await repo.updateOnboarding(draft.toGraphQLInput());
      if (!mounted) return;
      // PlanLoading mockea la generación del plan y navega a PlanReady.
      context.go('/onboarding/loading');
    } on ProfileRepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: ArenaTokens.danger),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final notifier = ref.read(onboardingDraftProvider.notifier);

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: TopBar(progress: 4 / 4, onBack: () => context.pop()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ScreenTitle(
                      title: 'Tu coach IA',
                      subtitle: 'Personalizamos cómo te va a acompañar.',
                    ),
                    const SizedBox(height: 18),
                    // Nickname
                    const SectionLabel('¿Cómo querés que te llame?'),
                    const SizedBox(height: 8),
                    TextInputCard(
                      hint: 'Ej: Ander, bro, campeón...',
                      controller: _nickname,
                      onChanged: (v) => notifier.update((d) => d.copyWith(nickname: v)),
                    ),
                    const SizedBox(height: 22),
                    // Goal
                    const SectionLabel('Tu objetivo principal'),
                    const SizedBox(height: 12),
                    _ChoiceGrid2Col(
                      options: [..._goals, const IconCardData(value: 'Otros', label: 'Otros', icon: LucideIcons.pencil)],
                      isSelected: (v) => draft.goal == v,
                      onSelect: (v) => notifier.update((d) => d.copyWith(goal: v)),
                      height: 104,
                      iconSize: 28,
                      radius: 18,
                    ),
                    if (draft.goal == 'Otros') ...[
                      const SizedBox(height: 10),
                      TextInputCard(
                        hint: 'Escribí tu objetivo',
                        controller: _goalNote,
                        maxLines: 3,
                        onChanged: (v) => notifier.update((d) => d.copyWith(goalNote: v)),
                      ),
                    ],
                    const SizedBox(height: 22),
                    // Place
                    const SectionLabel('¿Dónde vas a entrenar?'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < _places.length; i++) ...[
                          Expanded(
                            child: IconCard(
                              icon: _places[i].icon,
                              label: _places[i].label,
                              selected: draft.place == _places[i].value,
                              onTap: () => notifier.update((d) => d.copyWith(place: _places[i].value)),
                              height: 82,
                              iconSize: 23,
                              radius: 16,
                            ),
                          ),
                          if (i < _places.length - 1) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    // Days
                    const SectionLabel('Días por semana'),
                    const SizedBox(height: 10),
                    DaysSelector(
                      value: draft.daysPerWeek,
                      onChanged: (v) => notifier.update((d) => d.copyWith(daysPerWeek: v)),
                    ),
                    const SizedBox(height: 22),
                    // Motivation
                    const SectionLabel('¿Cómo querés que te motive?'),
                    const SizedBox(height: 12),
                    _ChoiceGrid2Col(
                      options: _tones,
                      isSelected: (v) => draft.coachTone == v,
                      onSelect: (v) => notifier.update((d) => d.copyWith(coachTone: v)),
                      height: 92,
                      iconSize: 24,
                      radius: 16,
                    ),
                  ],
                ),
              ),
            ),
            ActionBar(children: [
              AppButton(
                label: 'Crear mi plan',
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _ChoiceGrid2Col extends StatelessWidget {
  final List<IconCardData<String>> options;
  final bool Function(String) isSelected;
  final void Function(String) onSelect;
  final double height;
  final double iconSize;
  final double radius;

  const _ChoiceGrid2Col({
    required this.options,
    required this.isSelected,
    required this.onSelect,
    required this.height,
    required this.iconSize,
    required this.radius,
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
              onTap: () => onSelect(left.value),
              height: height,
              iconSize: iconSize,
              radius: radius,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: right != null
                ? IconCard(
                    icon: right.icon,
                    label: right.label,
                    selected: isSelected(right.value),
                    onTap: () => onSelect(right.value),
                    height: height,
                    iconSize: iconSize,
                    radius: radius,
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
