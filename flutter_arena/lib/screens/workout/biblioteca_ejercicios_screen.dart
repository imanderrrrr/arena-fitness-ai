import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class BibliotecaEjerciciosScreen extends StatelessWidget {
  const BibliotecaEjerciciosScreen({super.key});

  static const _muscleFilters = ['Todo', 'Pecho', 'Espalda', 'Pierna', 'Brazo', 'Hombro', 'Core'];
  static const _equipFilters = ['Sin equipo', 'Mancuernas', 'Barra', 'Máquinas', 'Cable', 'Banco'];

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Biblioteca',
      subtitle: '120+ ejercicios curados',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search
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
                Expanded(
                  child: Text('Buscar ejercicio...', style: ArenaText.input(color: ArenaTokens.textFaint)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in _muscleFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: f == 'Pecho' ? ArenaTokens.primary : ArenaTokens.surface,
                        border: f == 'Pecho' ? null : Border.all(color: ArenaTokens.border),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(f, style: ArenaText.cardTitle(size: 13, color: f == 'Pecho' ? Colors.white : ArenaTokens.ink)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in _equipFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: ArenaTokens.inset,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(f, style: ArenaText.cardTitle(size: 12)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const CoachBand(
            icon: LucideIcons.sparkles,
            message: 'Filtros aplicados a tu nivel y lesiones — no aparecen ejercicios que te puedan complicar.',
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Más usados por vos',
            child: Column(
              children: [
                for (final e in const [
                  ('Press de banca', 'Pecho · Mancuernas'),
                  ('Aperturas', 'Pecho · Mancuernas'),
                  ('Pull-ups', 'Espalda · Sin equipo'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ListRowCard(icon: LucideIcons.dumbbell, title: e.$1, subtitle: e.$2),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DetailSection(
            title: 'Todos los ejercicios',
            trailing: Text('120', style: ArenaText.subtitle().copyWith(fontSize: 12)),
            child: Column(
              children: [
                for (final e in const [
                  ('Press inclinado', 'Pecho · Banco · Mancuernas'),
                  ('Aperturas en polea', 'Pecho · Cable'),
                  ('Push-ups con palmada', 'Pecho · Sin equipo · Avanzado'),
                  ('Press con barra', 'Pecho · Barra'),
                  ('Crossover', 'Pecho · Cable'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ListRowCard(icon: LucideIcons.dumbbell, title: e.$1, subtitle: e.$2),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
