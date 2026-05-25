import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Resumen nutricional pasado al modal.
class ComidaRegistrada {
  final String nombre;
  final String tipoComida; // "desayuno", "almuerzo", "cena", "snack"
  final int calorias;
  final int proteinaG;
  final int carbosG;
  final int grasasG;

  const ComidaRegistrada({
    required this.nombre,
    required this.tipoComida,
    required this.calorias,
    required this.proteinaG,
    required this.carbosG,
    required this.grasasG,
  });
}

/// Muestra el bottom sheet "Comida registrada".
///
/// "Volver a Nutrición"   → cierra el sheet y vuelve al tab de nutrición.
/// "Registrar otra comida" → cierra el sheet y abre `/nutrition/registrar`.
Future<void> showComidaRegistradaModal(
  BuildContext context, {
  required ComidaRegistrada data,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: ArenaTokens.carbon.withValues(alpha: 0.72),
    useSafeArea: true,
    builder: (sheetCtx) => _ComidaRegistradaSheet(data: data),
  );
}

class _ComidaRegistradaSheet extends StatelessWidget {
  final ComidaRegistrada data;
  const _ComidaRegistradaSheet({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x331E1A16),
            blurRadius: 32,
            offset: Offset(0, -12),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle + close — alto fijo de 28 para que el close no se clippee.
              SizedBox(
                height: 28,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Handle centrado verticalmente, ligeramente arriba para parecer drag indicator.
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9D0BD),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Close button arriba a la derecha.
                    Positioned(
                      right: 0,
                      top: 0,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: ArenaTokens.inset,
                            shape: BoxShape.circle,
                            border: Border.all(color: ArenaTokens.border),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            LucideIcons.x,
                            size: 14,
                            color: ArenaTokens.textSec,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Heading: check + title + message
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F0EA),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFCFE3D6)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.check,
                      size: 19,
                      color: ArenaTokens.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Comida registrada',
                          style: ArenaText.h1().copyWith(
                            fontSize: 22,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Agregamos ${data.nombre} a tu ${data.tipoComida}.',
                          style: ArenaText.subtitle().copyWith(
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Nutrition summary card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: ArenaTokens.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ArenaTokens.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: _MacroCol(value: '${data.calorias}', label: 'KCAL')),
                    _Divider(),
                    Expanded(child: _MacroCol(value: '${data.proteinaG} g', label: 'PROTEÍNA')),
                    _Divider(),
                    Expanded(child: _MacroCol(value: '${data.carbosG} g', label: 'CARBOS')),
                    _Divider(),
                    Expanded(child: _MacroCol(value: '${data.grasasG} g', label: 'GRASAS')),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Primary CTA
              AppButton(
                label: 'Volver a Nutrición',
                onPressed: () {
                  Navigator.of(context).pop(); // cierra el sheet
                  // Vuelve al tab de nutrición. /home muestra el shell con tabs.
                  context.go('/home');
                },
              ),
              const SizedBox(height: 8),
              // Secondary CTA
              AppButton(
                label: 'Registrar otra comida',
                variant: AppButtonVariant.surface,
                leading: const Icon(
                  LucideIcons.plus,
                  size: 16,
                  color: ArenaTokens.ink,
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/nutrition/registrar');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroCol extends StatelessWidget {
  final String value;
  final String label;
  const _MacroCol({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: ArenaText.cardTitle(size: 16)),
        const SizedBox(height: 4),
        Text(
          label,
          style: ArenaText.eyebrow(color: ArenaTokens.textFaint)
              .copyWith(fontSize: 10, letterSpacing: 1.0),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: ArenaTokens.border);
  }
}
