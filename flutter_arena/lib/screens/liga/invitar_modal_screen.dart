import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';

/// Wrapper screen para ruta `/liga/invitar` — muestra el bottom sheet de
/// invitación con backdrop oscuro. Usa go_router para mantener compatibilidad
/// con la ruta existente.
class InvitarModalScreen extends StatefulWidget {
  const InvitarModalScreen({super.key});

  @override
  State<InvitarModalScreen> createState() => _InvitarModalScreenState();
}

class _InvitarModalScreenState extends State<InvitarModalScreen> {
  @override
  void initState() {
    super.initState();
    // Abrimos el sheet apenas se monta la screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    await showInvitarLigaModal(context);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: SizedBox.shrink(),
    );
  }
}

/// Muestra el bottom sheet "Invitá amigos a tu liga".
Future<void> showInvitarLigaModal(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: ArenaTokens.carbon.withValues(alpha: 0.9),
    useSafeArea: true,
    builder: (sheetCtx) => const _InvitarSheet(),
  );
}

class _InvitarSheet extends StatefulWidget {
  const _InvitarSheet();

  @override
  State<_InvitarSheet> createState() => _InvitarSheetState();
}

class _InvitarSheetState extends State<_InvitarSheet> {
  static const _codigo = 'FIT-8K2L';
  bool _toastVisible = false;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: _codigo));
    setState(() => _toastVisible = true);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => _toastVisible = false);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Container(
        decoration: const BoxDecoration(
          color: ArenaTokens.surface,
          boxShadow: [
            BoxShadow(
              color: Color(0x33221C16),
              blurRadius: 30,
              offset: Offset(0, -12),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                      child: Container(
                        width: 38, height: 4,
                        decoration: BoxDecoration(
                          color: ArenaTokens.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    // Header row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Invitá amigos a tu liga',
                                  style: ArenaText.h1().copyWith(fontSize: 18, height: 1.1),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Compartí tu código o dejá que escaneen el QR para unirse a tu liga semanal.',
                                  style: ArenaText.subtitle()
                                      .copyWith(fontSize: 12, fontWeight: FontWeight.w600, height: 1.3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Opacity(
                              opacity: 0.82,
                              child: Container(
                                width: 28, height: 28,
                                decoration: BoxDecoration(
                                  color: ArenaTokens.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: ArenaTokens.border),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(LucideIcons.x, size: 14, color: ArenaTokens.textSec),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // QR Card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
                      child: _QRCard(codigo: _codigo),
                    ),
                    // Explica wrapper
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                      child: _ExplicaSection(),
                    ),
                    // Botones
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 5, 18, 16),
                      child: Column(
                        children: [
                          AppButton(
                            label: 'Compartir invitación',
                            leading: const Icon(LucideIcons.share, size: 18, color: Colors.white),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Compartir: pendiente de integración nativa')),
                              );
                            },
                          ),
                          const SizedBox(height: 7),
                          AppButton(
                            label: 'Copiar código',
                            variant: AppButtonVariant.surface,
                            leading: const Icon(LucideIcons.copy, size: 15, color: ArenaTokens.ink),
                            onPressed: _copy,
                          ),
                          const SizedBox(height: 7),
                          AppButton(
                            label: 'Cerrar',
                            variant: AppButtonVariant.ghost,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Toast "Código copiado"
              Positioned(
                top: 410,
                left: 0, right: 0,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _toastVisible ? 0.94 : 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE1F0E6),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: ArenaTokens.success),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.check, size: 12, color: ArenaTokens.success),
                            const SizedBox(width: 6),
                            Text(
                              'Código copiado',
                              style: ArenaText.cardTitle(size: 11, color: ArenaTokens.success)
                                  .copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QRCard extends StatelessWidget {
  final String codigo;
  const _QRCard({required this.codigo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08221C16),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'ESCANEÁ PARA UNIRTE',
            style: ArenaText.eyebrow(color: ArenaTokens.textFaint)
                .copyWith(fontSize: 9, letterSpacing: 0.7, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            width: 148, height: 148,
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ArenaTokens.border, width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Icon(LucideIcons.qrCode, size: 108, color: ArenaTokens.carbon),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: ArenaTokens.ocreTint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'CÓDIGO DE LIGA',
              style: ArenaText.eyebrow(color: ArenaTokens.ocre)
                  .copyWith(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            codigo,
            style: ArenaText.h1(color: ArenaTokens.primary)
                .copyWith(fontSize: 24, letterSpacing: 1.3, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ExplicaSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Al unirse a tu liga', style: ArenaText.cardTitle(size: 13)),
        const SizedBox(height: 6),
        Row(
          children: const [
            Expanded(
              child: _ExplicaChip(
                icon: LucideIcons.circleDot,
                label: 'Puntos',
                iconColor: ArenaTokens.primary,
                iconBg: ArenaTokens.primaryTint,
              ),
            ),
            SizedBox(width: 6),
            Expanded(
              child: _ExplicaChip(
                icon: LucideIcons.zap,
                label: 'Racha',
                iconColor: ArenaTokens.ocre,
                iconBg: ArenaTokens.ocreTint,
              ),
            ),
            SizedBox(width: 6),
            Expanded(
              child: _ExplicaChip(
                icon: LucideIcons.target,
                label: 'Reto semanal',
                iconColor: ArenaTokens.success,
                iconBg: Color(0xFFE1F0E6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Tus amigos entran directo a competir con vos.',
          style: ArenaText.subtitle().copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.25),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ExplicaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBg;
  const _ExplicaChip({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ArenaTokens.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Row(
        children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, size: 11, color: iconColor),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              style: ArenaText.cardTitle(size: 10.5)
                  .copyWith(fontWeight: FontWeight.w700, height: 1.15),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
