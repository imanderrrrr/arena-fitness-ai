import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Modal genérico de confirmación con bottom sheet sobre dim backdrop.
class ModalConfirmacionScreen extends StatelessWidget {
  const ModalConfirmacionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.carbon.withValues(alpha: 0.72),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: GestureDetector(onTap: () => context.pop(), behavior: HitTestBehavior.opaque)),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              decoration: const BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: ArenaTokens.border, borderRadius: BorderRadius.circular(999))),
                  const SizedBox(height: 24),
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      color: ArenaTokens.ocreTint,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(LucideIcons.alertTriangle, size: 36, color: ArenaTokens.ocre),
                  ),
                  const SizedBox(height: 16),
                  Text('¿Salirte de la liga?', textAlign: TextAlign.center, style: ArenaText.h1().copyWith(fontSize: 22)),
                  const SizedBox(height: 8),
                  Text(
                    'Vas a perder tus puntos de esta semana. Podés volver a unirte cuando quieras.',
                    textAlign: TextAlign.center,
                    style: ArenaText.subtitle(),
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Sí, salir',
                    variant: AppButtonVariant.dark,
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Cancelar',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
