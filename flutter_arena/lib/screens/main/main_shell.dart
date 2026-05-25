import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme.dart';
import '../../widgets/main_tab_bar.dart';
import '../../widgets/page_enter.dart';
import 'inicio_tab.dart';
import 'liga_tab.dart';
import 'nutricion_tab.dart';
import 'perfil_tab.dart';
import 'rutina_tab.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  MainTab _active = MainTab.inicio;

  // Cada cambio a un tab incrementa su contador. Usamos el contador como
  // restartKey del PageEnter del tab, así la animación se vuelve a disparar
  // cada vez que el usuario "entra" al tab (los hijos siguen montados dentro
  // del IndexedStack — se preserva su estado interno).
  final Map<MainTab, int> _activations = {
    for (final t in MainTab.values) t: t == MainTab.inicio ? 1 : 0,
  };

  void _onTabChanged(MainTab t) {
    if (t == _active) return;
    setState(() {
      _active = t;
      _activations[t] = (_activations[t] ?? 0) + 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          sizing: StackFit.expand,
          index: _active.index,
          children: [
            PageEnter(restartKey: _activations[MainTab.inicio], child: const InicioTab()),
            PageEnter(restartKey: _activations[MainTab.rutina], child: const RutinaTab()),
            PageEnter(restartKey: _activations[MainTab.nutricion], child: const NutricionTab()),
            PageEnter(restartKey: _activations[MainTab.liga], child: const LigaTab()),
            PageEnter(restartKey: _activations[MainTab.perfil], child: const PerfilTab()),
          ],
        ),
      ),
      bottomNavigationBar: MainTabBar(
        active: _active,
        onChanged: _onTabChanged,
      ),
    );
  }
}
