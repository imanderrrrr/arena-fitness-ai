import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class BuscarAlimentoScreen extends StatelessWidget {
  const BuscarAlimentoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Buscar alimento',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              border: Border.all(color: ArenaTokens.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.search, size: 18, color: ArenaTokens.textSec),
                const SizedBox(width: 10),
                Expanded(child: Text('palta, huevo, yogur...', style: ArenaText.input(color: ArenaTokens.textFaint))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              for (final t in const ['Palta', 'Huevo', 'Yogur', 'Pollo', 'Atún', 'Avena', 'Banana', 'Pan integral'])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: ArenaTokens.inset,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(t, style: ArenaText.cardTitle(size: 12)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Resultados', style: ArenaText.cardTitle(size: 14)),
          const SizedBox(height: 10),
          for (final r in const [
            ('Yogur natural sin azúcar', '100 g · 60 kcal · P 8 g', LucideIcons.milk),
            ('Yogur griego', '100 g · 110 kcal · P 10 g', LucideIcons.milk),
            ('Yogur de fruta', '100 g · 95 kcal · P 4 g', LucideIcons.apple),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ListRowCard(icon: r.$3, title: r.$1, subtitle: r.$2),
            ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Yogur natural sin azúcar',
            child: Container(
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
                      Expanded(child: Text('Porción', style: ArenaText.cardTitle(size: 13))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: ArenaTokens.inset, borderRadius: BorderRadius.circular(999)),
                        child: Text('150 g', style: ArenaText.cardTitle(size: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _NutriRow(label: 'Calorías', value: '90 kcal')),
                      Expanded(child: _NutriRow(label: 'Proteína', value: '12 g')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _NutriRow(label: 'Carbos', value: '6 g')),
                      Expanded(child: _NutriRow(label: 'Grasas', value: '2 g')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Comida',
            child: Wrap(
              spacing: 8,
              children: [
                for (final m in const ['Desayuno', 'Merienda', 'Snack'])
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: m == 'Merienda' ? ArenaTokens.primary : ArenaTokens.surface,
                      border: m == 'Merienda' ? null : Border.all(color: ArenaTokens.border),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(m, style: ArenaText.cardTitle(size: 13, color: m == 'Merienda' ? Colors.white : ArenaTokens.ink)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.shield, size: 14, color: ArenaTokens.textSec),
                const SizedBox(width: 6),
                Text('Datos curados por nutricionistas', style: ArenaText.subtitle().copyWith(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
      actions: const [AppButton(label: 'Registrar')],
    );
  }
}

class _NutriRow extends StatelessWidget {
  final String label;
  final String value;
  const _NutriRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: ArenaTokens.inset, borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: ArenaText.subtitle().copyWith(fontSize: 12)),
            Text(value, style: ArenaText.cardTitle(size: 13)),
          ],
        ),
      ),
    );
  }
}
