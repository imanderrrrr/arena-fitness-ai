import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/technique/technique.dart';
import '../../providers/technique_providers.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class VerTecnicaScreen extends ConsumerWidget {
  final String? workoutId;
  final int exerciseIndex;

  const VerTecnicaScreen({
    super.key,
    this.workoutId,
    this.exerciseIndex = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (workoutId == null) {
      return const DetailScaffold(
        title: 'Técnica',
        body: _Center(message: 'Falta indicar el ejercicio.', danger: true),
        actions: [],
      );
    }

    final params = (workoutId: workoutId!, exerciseIndex: exerciseIndex);
    final techAsync = ref.watch(exerciseTechniqueProvider(params));

    return techAsync.when(
      loading: () => const DetailScaffold(
        title: 'Técnica',
        body: _Center(message: 'Buscando técnica del ejercicio…'),
        actions: [],
      ),
      error: (e, _) => DetailScaffold(
        title: 'Técnica',
        body: _Center(message: 'No pude cargar: $e', danger: true),
        actions: const [],
      ),
      data: (technique) => _TechniqueView(technique: technique),
    );
  }
}

class _TechniqueView extends StatelessWidget {
  final ExerciseTechnique technique;
  const _TechniqueView({required this.technique});

  Future<void> _openYoutube(BuildContext context) async {
    final url = technique.videoUrl?.isNotEmpty == true
        ? Uri.parse(technique.videoUrl!)
        : Uri.parse(
            'https://www.youtube.com/results?search_query=${Uri.encodeComponent(technique.videoSearchQuery)}',
          );
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No pude abrir el video. URL: ${url.toString()}')),
      );
    }
  }

  String _subtitleText() {
    final parts = <String>[technique.muscleGroup];
    if (technique.equipment != null && technique.equipment!.isNotEmpty) {
      parts.add(technique.equipment!);
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Técnica',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Animación si hay imágenes; sino card con play que abre YouTube.
          if (technique.hasAnimation)
            _ExerciseAnimation(imageUrls: technique.imageUrls)
          else
            GestureDetector(
              onTap: () => _openYoutube(context),
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: ArenaTokens.carbon,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: ArenaTokens.primary,
                        shape: BoxShape.circle,
                        boxShadow: ArenaTokens.shadowPrimaryGlow,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(LucideIcons.play,
                          size: 28, color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Buscar tutorial en YouTube',
                      style: ArenaText.cardTitle(
                              size: 12, color: ArenaTokens.surface)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(technique.exerciseName,
              style: ArenaText.h1().copyWith(fontSize: 24)),
          const SizedBox(height: 4),
          Text(_subtitleText(), style: ArenaText.subtitle()),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (technique.level != null && technique.level!.isNotEmpty)
                _Chip(label: technique.level!),
              _Chip(label: '${technique.sets} × ${technique.reps}'),
              _Chip(label: '${technique.restSeconds}s descanso'),
            ],
          ),
          const SizedBox(height: 16),
          if (technique.steps.isNotEmpty)
            DetailSection(
              title: 'Cómo se hace',
              child: Column(
                children: [
                  for (var i = 0; i < technique.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                                color: ArenaTokens.primary,
                                shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text('${i + 1}',
                                style: ArenaText.cardTitle(
                                    size: 13, color: Colors.white)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              technique.steps[i],
                              style: ArenaText.subtitle(color: ArenaTokens.ink)
                                  .copyWith(fontSize: 14, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (technique.warnings.isNotEmpty) ...[
            const SizedBox(height: 16),
            DetailSection(
              title: 'Cuidá',
              child: Column(
                children: [
                  for (final w in technique.warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: ArenaTokens.ocreTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(LucideIcons.shieldAlert,
                                size: 18, color: ArenaTokens.ocre),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                w,
                                style:
                                    ArenaText.subtitle(color: ArenaTokens.ink)
                                        .copyWith(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (technique.coachTip.isNotEmpty) ...[
            const SizedBox(height: 16),
            CoachBand(
              icon: LucideIcons.messageCircle,
              message: technique.coachTip,
            ),
          ],
          if (technique.musclesWorked.isNotEmpty) ...[
            const SizedBox(height: 16),
            DetailSection(
              title: 'Músculos trabajados',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in technique.musclesWorked)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: ArenaTokens.primaryTint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(m,
                          style: ArenaText.cardTitle(
                              size: 12, color: ArenaTokens.primaryPress)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          label: 'Ver tutorial en YouTube',
          variant: AppButtonVariant.surface,
          leading: const Icon(LucideIcons.youtube,
              size: 18, color: ArenaTokens.ink),
          onPressed: () => _openYoutube(context),
        ),
      ],
    );
  }
}

/// Anima entre 2+ imágenes en bucle. El dataset Free Exercise DB suele
/// proveer 2 frames (posición inicial / final del movimiento).
class _ExerciseAnimation extends StatefulWidget {
  final List<String> imageUrls;
  const _ExerciseAnimation({required this.imageUrls});

  @override
  State<_ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<_ExerciseAnimation> {
  int _frame = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (!mounted) return;
      setState(() {
        _frame = (_frame + 1) % widget.imageUrls.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ArenaTokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Image.network(
                widget.imageUrls[_frame],
                key: ValueKey(_frame),
                fit: BoxFit.contain,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(
                        color: ArenaTokens.primary),
                  );
                },
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(LucideIcons.imageOff,
                      size: 40, color: ArenaTokens.textFaint),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ArenaTokens.carbon.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_frame + 1}/${widget.imageUrls.length}',
                style:
                    ArenaText.cardTitle(size: 10, color: ArenaTokens.surface)
                        .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: ArenaTokens.inset,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: ArenaText.cardTitle(size: 12)),
    );
  }
}

class _Center extends StatelessWidget {
  final String message;
  final bool danger;
  const _Center({required this.message, this.danger = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!danger)
            const CircularProgressIndicator(color: ArenaTokens.primary),
          if (!danger) const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: ArenaText.subtitle(
                  color: danger ? ArenaTokens.danger : ArenaTokens.textSec)),
        ],
      ),
    );
  }
}
