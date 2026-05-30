import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/meal_analysis.dart';
import '../../providers/meal_log_providers.dart';
import '../../providers/plan_providers.dart' show formatClientDate;
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';
import 'comida_registrada_modal.dart';
import 'meal_flow_args.dart';

/// Revisión del análisis por foto. Muestra la estimación REAL del backend y
/// deja confirmarla (registra una comida ad-hoc) o corregirla a mano.
class RevisionComidaScreen extends ConsumerStatefulWidget {
  final RevisionComidaArgs? args;
  const RevisionComidaScreen({super.key, this.args});

  @override
  ConsumerState<RevisionComidaScreen> createState() =>
      _RevisionComidaScreenState();
}

class _RevisionComidaScreenState extends ConsumerState<RevisionComidaScreen> {
  String? _selectedMeal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedMeal = widget.args?.mealName;
  }

  MealAnalysis? get _analysis => widget.args?.analysis;

  Future<void> _onConfirm() async {
    final a = _analysis;
    if (a == null || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(logMealNotifierProvider.notifier).logCustomMeal(
            clientDate: formatClientDate(DateTime.now()),
            name: a.dishName,
            mealName: _selectedMeal,
            calories: a.calories,
            proteinG: a.proteinG,
            carbsG: a.carbsG,
            fatsG: a.fatsG,
          );
      if (!mounted) return;
      setState(() => _saving = false);
      await showComidaRegistradaModal(
        context,
        data: ComidaRegistrada(
          nombre: a.dishName,
          tipoComida: _selectedMeal?.toLowerCase() ?? 'registro del día',
          calorias: a.calories,
          proteinaG: a.proteinG,
          carbosG: a.carbsG,
          grasasG: a.fatsG,
        ),
      );
      if (mounted && context.canPop()) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No pude registrar la comida. $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _goEdit() {
    context.push(
      '/nutrition/editar-datos',
      extra: EditarComidaArgs(analysis: _analysis, mealName: _selectedMeal),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _analysis;

    // Defensa: si se entró a la ruta sin análisis (deep-link, back raro),
    // no mostramos datos inventados — guiamos a sacar la foto.
    if (a == null) {
      return _NoArgsScaffold(onBack: () => context.go('/nutrition/registrar'));
    }

    // La foto no contiene comida: nada que confirmar.
    if (!a.isFood) {
      return _NotFoodScaffold(
        imageBytes: widget.args?.imageBytes,
        dishName: a.dishName,
        onRetry: () => context.go('/nutrition/registrar'),
        onManual: _goEdit,
      );
    }

    return DetailScaffold(
      title: 'Revisar comida',
      subtitle: 'Confirmá si lo detecté bien',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Preview(imageBytes: widget.args?.imageBytes),
          const SizedBox(height: 14),
          _DetectedCard(analysis: a),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _MacroChip(
                      label: 'Calorías', value: '${a.calories}', unit: 'kcal')),
              const SizedBox(width: 8),
              Expanded(
                  child: _MacroChip(
                      label: 'Proteína', value: '${a.proteinG}', unit: 'g')),
              const SizedBox(width: 8),
              Expanded(
                  child: _MacroChip(
                      label: 'Carbos', value: '${a.carbsG}', unit: 'g')),
              const SizedBox(width: 8),
              Expanded(
                  child: _MacroChip(
                      label: 'Grasas', value: '${a.fatsG}', unit: 'g')),
            ],
          ),
          if (a.components.isNotEmpty) ...[
            const SizedBox(height: 14),
            DetailSection(
              title: 'Detalle',
              child: Column(
                children: [
                  for (final c in a.components)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: ArenaTokens.surface,
                          border: Border.all(color: ArenaTokens.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                child: Text(c.name,
                                    style: ArenaText.cardTitle(size: 14))),
                            if (c.quantity.isNotEmpty)
                              Text(c.quantity,
                                  style: ArenaText.subtitle()
                                      .copyWith(fontSize: 12)),
                            const SizedBox(width: 14),
                            Text('${c.calories} kcal',
                                style: ArenaText.cardTitle(size: 13)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          DetailSection(
            title: 'Comida',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in kMealTypes)
                  GestureDetector(
                    onTap: () => setState(
                        () => _selectedMeal = _selectedMeal == m ? null : m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: m == _selectedMeal
                            ? ArenaTokens.primary
                            : ArenaTokens.surface,
                        border: m == _selectedMeal
                            ? null
                            : Border.all(color: ArenaTokens.border),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(m,
                          style: ArenaText.cardTitle(
                              size: 13,
                              color: m == _selectedMeal
                                  ? Colors.white
                                  : ArenaTokens.ink)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const CoachBand(
            icon: LucideIcons.info,
            message:
                'Si algo no coincide, tocá "Editar a mano" para corregir el plato o los macros.',
          ),
        ],
      ),
      actions: [
        AppButton(
          label: _saving ? 'Registrando…' : 'Confirmar',
          loading: _saving,
          onPressed: _saving ? null : _onConfirm,
        ),
        AppButton(
          label: 'Editar a mano',
          variant: AppButtonVariant.surface,
          onPressed: _saving ? null : _goEdit,
        ),
      ],
    );
  }
}

// ─── Sub-widgets ────────────────────────────────────────────────

class _Preview extends StatelessWidget {
  final dynamic imageBytes; // Uint8List?
  const _Preview({required this.imageBytes});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ArenaTokens.carbon,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: imageBytes != null
          ? Image.memory(imageBytes, fit: BoxFit.cover, width: double.infinity)
          : const Icon(LucideIcons.image, size: 56, color: ArenaTokens.textFaint),
    );
  }
}

class _DetectedCard extends StatelessWidget {
  final MealAnalysis analysis;
  const _DetectedCard({required this.analysis});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (analysis.confidence) {
      MealConfidence.alta => (ArenaTokens.success, 'Alta'),
      MealConfidence.media => (ArenaTokens.ocre, 'Media'),
      MealConfidence.baja => (ArenaTokens.danger, 'Baja'),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Lo que detecté', style: ArenaText.eyebrow()),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.zap, size: 12, color: color),
                    const SizedBox(width: 4),
                    Text(label, style: ArenaText.cardTitle(size: 11, color: color)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(analysis.dishName, style: ArenaText.h1().copyWith(fontSize: 20)),
          if (analysis.portionDescription.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(analysis.portionDescription, style: ArenaText.subtitle()),
          ],
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  const _MacroChip(
      {required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: ArenaText.eyebrow().copyWith(fontSize: 9)),
          const SizedBox(height: 4),
          Text(value, style: ArenaText.cardTitle(size: 15)),
          Text(unit, style: ArenaText.subtitle().copyWith(fontSize: 10)),
        ],
      ),
    );
  }
}

/// Estado cuando la foto no contiene comida.
class _NotFoodScaffold extends StatelessWidget {
  final dynamic imageBytes;
  final String dishName;
  final VoidCallback onRetry;
  final VoidCallback onManual;
  const _NotFoodScaffold({
    required this.imageBytes,
    required this.dishName,
    required this.onRetry,
    required this.onManual,
  });

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Revisar comida',
      subtitle: 'No reconocí comida',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Preview(imageBytes: imageBytes),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ArenaTokens.ocreTint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.imageOff, size: 20, color: ArenaTokens.ocre),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No pude identificar comida en la foto',
                          style: ArenaText.cardTitle(size: 14)),
                      const SizedBox(height: 4),
                      Text(
                        dishName.isNotEmpty
                            ? 'Detecté: $dishName. Probá con una foto más clara del plato, o cargá la comida a mano.'
                            : 'Probá con una foto más clara del plato, o cargá la comida a mano.',
                        style: ArenaText.subtitle(color: ArenaTokens.ink)
                            .copyWith(fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        AppButton(label: 'Sacar otra foto', onPressed: onRetry),
        AppButton(
            label: 'Cargar a mano',
            variant: AppButtonVariant.surface,
            onPressed: onManual),
      ],
    );
  }
}

/// Estado defensivo: se llegó a la ruta sin un análisis.
class _NoArgsScaffold extends StatelessWidget {
  final VoidCallback onBack;
  const _NoArgsScaffold({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Revisar comida',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const Icon(LucideIcons.camera, size: 48, color: ArenaTokens.textFaint),
          const SizedBox(height: 16),
          Text('Sacá una foto para analizar tu comida',
              textAlign: TextAlign.center,
              style: ArenaText.cardTitle(size: 15)),
        ],
      ),
      actions: [AppButton(label: 'Ir a la cámara', onPressed: onBack)],
    );
  }
}
