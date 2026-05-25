import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

class EditarDatosScreen extends StatelessWidget {
  const EditarDatosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Tus datos',
      subtitle: 'Cambialos cuando quieras',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CoachBand(
            icon: LucideIcons.shield,
            message: 'Solo vos y el coach IA ven esto. Nada se comparte.',
          ),
          const SizedBox(height: 16),
          DetailSection(
            title: 'Sobre vos',
            child: ListRowCard(
              icon: LucideIcons.user,
              title: 'Sobre vos',
              subtitle: 'Edad, peso, altura, actividad',
              onTap: () => context.push('/perfil/sobre-vos'),
            ),
          ),
          const SizedBox(height: 10),
          ListRowCard(
            icon: LucideIcons.heart,
            title: 'Cuidado personal',
            subtitle: 'Lesiones y salud',
            onTap: () => context.push('/perfil/cuidado'),
          ),
          const SizedBox(height: 10),
          ListRowCard(
            icon: LucideIcons.apple,
            title: 'Alimentación',
            subtitle: 'Alergias y restricciones',
            onTap: () => context.push('/perfil/alimentacion'),
          ),
          const SizedBox(height: 10),
          ListRowCard(
            icon: LucideIcons.target,
            title: 'Entrenamiento y coach',
            subtitle: 'Objetivo, días, tono del coach',
            onTap: () => context.push('/perfil/coach'),
          ),
        ],
      ),
    );
  }
}
