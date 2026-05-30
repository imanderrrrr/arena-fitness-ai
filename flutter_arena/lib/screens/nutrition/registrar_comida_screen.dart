import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/meal_analysis_repository.dart';
import '../../providers/meal_analysis_providers.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';
import 'meal_flow_args.dart';

class RegistrarComidaScreen extends ConsumerStatefulWidget {
  const RegistrarComidaScreen({super.key});

  @override
  ConsumerState<RegistrarComidaScreen> createState() =>
      _RegistrarComidaScreenState();
}

class _RegistrarComidaScreenState extends ConsumerState<RegistrarComidaScreen> {
  final _picker = ImagePicker();
  String? _selectedMeal;
  bool _analyzing = false;

  Future<void> _onTapPhoto() async {
    if (_analyzing) return;
    final source = await _chooseSource();
    if (source == null) return;
    await _pickAndAnalyze(source);
  }

  /// Bottom sheet: tomar foto vs elegir de galería.
  Future<ImageSource?> _chooseSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9D0BD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              ListRowCardless(
                icon: LucideIcons.camera,
                title: 'Tomar foto',
                subtitle: 'Usá la cámara',
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
              ListRowCardless(
                icon: LucideIcons.image,
                title: 'Elegir de galería',
                subtitle: 'Una foto que ya tenés',
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    // Comprime al capturar: 1280px de lado mayor + calidad 70 deja imágenes
    // chicas (~100-300 KB) que igual reconocen bien la comida.
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(
        source == ImageSource.camera
            ? 'No pude abrir la cámara. Revisá los permisos.'
            : 'No pude abrir la galería. Revisá los permisos.',
      );
      return;
    }
    if (file == null) return; // el usuario canceló

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _analyzing = true);

    try {
      final analysis = await ref.read(mealAnalysisRepositoryProvider).analyze(
            imageBase64: base64Encode(bytes),
          );
      if (!mounted) return;
      setState(() => _analyzing = false);
      context.push(
        '/nutrition/revision',
        extra: RevisionComidaArgs(
          analysis: analysis,
          imageBytes: bytes,
          mealName: _selectedMeal,
        ),
      );
    } on MealAnalysisRepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      _showError('No pude analizar la foto. Probá de nuevo.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        DetailScaffold(
          title: 'Registrar comida',
          subtitle: 'Tomá una foto y la analizo',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Área de captura
              GestureDetector(
                onTap: _onTapPhoto,
                child: Container(
                  height: 320,
                  decoration: BoxDecoration(
                    color: ArenaTokens.carbon,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: ArenaTokens.primary,
                          shape: BoxShape.circle,
                          boxShadow: ArenaTokens.shadowPrimaryGlow,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(LucideIcons.camera,
                            size: 40, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text('Sacar foto',
                          style: ArenaText.cardTitle(
                              size: 14, color: ArenaTokens.surface)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.shield,
                        size: 14, color: ArenaTokens.textSec),
                    const SizedBox(width: 6),
                    Text('La foto no se guarda. Solo analizo macros.',
                        style: ArenaText.subtitle().copyWith(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DetailSection(
                title: 'O usá otra forma',
                child: Column(
                  children: [
                    ListRowCard(
                        icon: LucideIcons.search,
                        title: 'Buscar alimento',
                        subtitle: 'Base de datos curada',
                        onTap: () => context.push('/nutrition/buscar')),
                    const SizedBox(height: 10),
                    ListRowCard(
                        icon: LucideIcons.bookmark,
                        title: 'Recetas guardadas',
                        subtitle: 'Tus favoritas',
                        onTap: () => context.push('/nutrition/recetas')),
                    const SizedBox(height: 10),
                    ListRowCard(
                        icon: LucideIcons.pencil,
                        title: 'Agregar manualmente',
                        subtitle: 'Si no encontrás el alimento',
                        onTap: () => context.push(
                              '/nutrition/editar-datos',
                              extra: EditarComidaArgs(mealName: _selectedMeal),
                            )),
                    const SizedBox(height: 10),
                    ListRowCard(
                        icon: LucideIcons.sparkles,
                        title: 'Sugerencias del coach',
                        subtitle: 'Ideas según tu plan',
                        onTap: () => context.push('/nutrition/sugerencias')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DetailSection(
                title: '¿Para qué comida?',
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
            ],
          ),
        ),
        if (_analyzing) const _AnalyzingOverlay(),
      ],
    );
  }
}

/// Overlay full-screen mientras el backend analiza la foto.
class _AnalyzingOverlay extends StatelessWidget {
  const _AnalyzingOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: ArenaTokens.carbon.withValues(alpha: 0.72),
        alignment: Alignment.center,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          decoration: BoxDecoration(
            color: ArenaTokens.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: ArenaTokens.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text('Analizando tu comida…',
                  style: ArenaText.cardTitle(size: 15)),
              const SizedBox(height: 4),
              Text('Estimando porción y macros',
                  style: ArenaText.subtitle().copyWith(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila tipo lista sin borde, para el bottom sheet de selección de fuente.
class ListRowCardless extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const ListRowCardless({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ArenaTokens.inset,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: ArenaTokens.carbon),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ArenaText.cardTitle(size: 15)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: ArenaText.subtitle().copyWith(fontSize: 12)),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight,
                size: 18, color: ArenaTokens.textFaint),
          ],
        ),
      ),
    );
  }
}
