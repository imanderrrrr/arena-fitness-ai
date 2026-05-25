import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';
import 'comida_registrada_modal.dart';

class RevisionComidaScreen extends StatelessWidget {
  const RevisionComidaScreen({super.key});

  Future<void> _onConfirm(BuildContext context) async {
    await showComidaRegistradaModal(
      context,
      data: const ComidaRegistrada(
        nombre: 'Pollo grillado con arroz y verduras',
        tipoComida: 'almuerzo',
        calorias: 520,
        proteinaG: 38,
        carbosG: 52,
        grasasG: 14,
      ),
    );
    if (context.mounted && context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Revisar comida',
      subtitle: 'Confirmá si lo detecté bien',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Preview
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: ArenaTokens.carbon,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const Icon(LucideIcons.image, size: 56, color: ArenaTokens.textFaint),
          ),
          const SizedBox(height: 14),
          // Detected
          Container(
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: ArenaTokens.success.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.zap, size: 12, color: ArenaTokens.success),
                          const SizedBox(width: 4),
                          Text('Alta', style: ArenaText.cardTitle(size: 11, color: ArenaTokens.success)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Pollo grillado con arroz y verduras', style: ArenaText.h1().copyWith(fontSize: 20)),
                const SizedBox(height: 4),
                Text('~ 1 plato · 320 g', style: ArenaText.subtitle()),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _MacroChip(label: 'Calorías', value: '520', unit: 'kcal')),
              const SizedBox(width: 8),
              Expanded(child: _MacroChip(label: 'Proteína', value: '38', unit: 'g')),
              const SizedBox(width: 8),
              Expanded(child: _MacroChip(label: 'Carbos', value: '52', unit: 'g')),
              const SizedBox(width: 8),
              Expanded(child: _MacroChip(label: 'Grasas', value: '14', unit: 'g')),
            ],
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Detalle',
            child: Column(
              children: [
                for (final c in const [
                  ('Pechuga de pollo', '160 g', '260 kcal'),
                  ('Arroz integral', '100 g', '130 kcal'),
                  ('Brócoli', '60 g', '20 kcal'),
                  ('Aceite de oliva', '5 ml', '45 kcal'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: ArenaTokens.surface,
                        border: Border.all(color: ArenaTokens.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(c.$1, style: ArenaText.cardTitle(size: 14))),
                          Text(c.$2, style: ArenaText.subtitle().copyWith(fontSize: 12)),
                          const SizedBox(width: 14),
                          Text(c.$3, style: ArenaText.cardTitle(size: 13)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Comida',
            child: Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (final m in const ['Desayuno', 'Almuerzo', 'Merienda', 'Cena'])
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: m == 'Almuerzo' ? ArenaTokens.primary : ArenaTokens.surface,
                      border: m == 'Almuerzo' ? null : Border.all(color: ArenaTokens.border),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(m, style: ArenaText.cardTitle(size: 13, color: m == 'Almuerzo' ? Colors.white : ArenaTokens.ink)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const CoachBand(
            icon: LucideIcons.info,
            message: 'Si algo no está bien, tocá el ingrediente para corregir o tachar.',
          ),
        ],
      ),
      actions: [
        AppButton(label: 'Confirmar', onPressed: () => _onConfirm(context)),
        AppButton(
          label: 'Editar a mano',
          variant: AppButtonVariant.surface,
          onPressed: () => context.push('/nutrition/editar-datos'),
        ),
      ],
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  const _MacroChip({required this.label, required this.value, required this.unit});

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
