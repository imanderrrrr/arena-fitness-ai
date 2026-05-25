import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class RegistrarComidaScreen extends StatelessWidget {
  const RegistrarComidaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Registrar comida',
      subtitle: 'Tomá una foto y la analizo',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Camera preview placeholder
          GestureDetector(
            onTap: () => context.push('/nutrition/revision'),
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
                    width: 84, height: 84,
                    decoration: BoxDecoration(
                      color: ArenaTokens.primary,
                      shape: BoxShape.circle,
                      boxShadow: ArenaTokens.shadowPrimaryGlow,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(LucideIcons.camera, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text('Sacar foto', style: ArenaText.cardTitle(size: 14, color: ArenaTokens.surface)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.shield, size: 14, color: ArenaTokens.textSec),
                const SizedBox(width: 6),
                Text('La foto no se guarda. Solo analizo macros.', style: ArenaText.subtitle().copyWith(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'O usá otra forma',
            child: Column(
              children: [
                ListRowCard(icon: LucideIcons.search, title: 'Buscar alimento', subtitle: 'Base de datos curada', onTap: () => context.push('/nutrition/buscar')),
                const SizedBox(height: 10),
                ListRowCard(icon: LucideIcons.bookmark, title: 'Recetas guardadas', subtitle: 'Tus favoritas', onTap: () => context.push('/nutrition/recetas')),
                const SizedBox(height: 10),
                ListRowCard(icon: LucideIcons.pencil, title: 'Agregar manualmente', subtitle: 'Si no encontrás el alimento', onTap: () => context.push('/nutrition/agregar')),
                const SizedBox(height: 10),
                ListRowCard(icon: LucideIcons.sparkles, title: 'Sugerencias del coach', subtitle: 'Ideas según tu plan', onTap: () => context.push('/nutrition/sugerencias')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: '¿Para qué comida?',
            child: Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (final m in const ['Desayuno', 'Almuerzo', 'Merienda', 'Cena', 'Snack'])
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
          const SizedBox(height: 16),
          const CoachBand(
            icon: LucideIcons.utensils,
            message: 'Te falta proteína. Si la merienda no incluye, lo aviso.',
          ),
        ],
      ),
    );
  }
}
