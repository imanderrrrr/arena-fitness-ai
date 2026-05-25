import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/onboarding_shared.dart';

class AgregarManualmenteScreen extends StatelessWidget {
  const AgregarManualmenteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Agregar a mano',
      subtitle: 'Si no encontrás el alimento',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSection(
            title: 'Datos básicos',
            child: Column(
              children: const [
                SizedBox(height: 4),
                TextInputCard(hint: 'Nombre del alimento'),
                SizedBox(height: 10),
                TextInputCard(hint: 'Porción (ej: 100 g)'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Datos nutricionales',
            child: Column(
              children: [
                Row(children: const [
                  Expanded(child: TextInputCard(hint: 'Calorías (kcal)')),
                  SizedBox(width: 10),
                  Expanded(child: TextInputCard(hint: 'Proteína (g)')),
                ]),
                const SizedBox(height: 10),
                Row(children: const [
                  Expanded(child: TextInputCard(hint: 'Carbos (g)')),
                  SizedBox(width: 10),
                  Expanded(child: TextInputCard(hint: 'Grasas (g)')),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DetailSection(
            title: 'Componentes (opcional)',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                border: Border.all(color: ArenaTokens.border, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.plus, size: 18, color: ArenaTokens.primary),
                  const SizedBox(width: 8),
                  Text('Agregar ingrediente', style: ArenaText.cardTitle(size: 14, color: ArenaTokens.primary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ArenaTokens.ocreTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.info, size: 18, color: ArenaTokens.ocre),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cargá los valores del envase. Si querés, lo guardo a tu lista personal y lo encontrás rápido la próxima.',
                    style: ArenaText.subtitle(color: ArenaTokens.ink).copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: const [
        AppButton(label: 'Guardar y registrar'),
        AppButton(label: 'Solo registrar esta vez', variant: AppButtonVariant.surface),
      ],
    );
  }
}
