import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';

enum MainTab { inicio, rutina, nutricion, liga, perfil }

class _TabSpec {
  final MainTab tab;
  final String label;
  final IconData icon;
  const _TabSpec(this.tab, this.label, this.icon);
}

const _tabs = [
  _TabSpec(MainTab.inicio, 'Inicio', LucideIcons.home),
  _TabSpec(MainTab.rutina, 'Rutina', LucideIcons.dumbbell),
  _TabSpec(MainTab.nutricion, 'Nutrición', LucideIcons.apple),
  _TabSpec(MainTab.liga, 'Liga', LucideIcons.trophy),
  _TabSpec(MainTab.perfil, 'Perfil', LucideIcons.user),
];

class MainTabBar extends StatelessWidget {
  final MainTab active;
  final ValueChanged<MainTab> onChanged;
  const MainTabBar({super.key, required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: const BoxDecoration(color: ArenaTokens.carbon),
      child: Row(
        children: [
          for (final spec in _tabs)
            Expanded(
              child: _TabButton(
                spec: spec,
                active: spec.tab == active,
                onTap: () => onChanged(spec.tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final _TabSpec spec;
  final bool active;
  final VoidCallback onTap;
  const _TabButton({required this.spec, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? ArenaTokens.primary : ArenaTokens.textFaint;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(spec.icon, size: 21, color: color),
          const SizedBox(height: 4),
          Text(
            spec.label,
            style: ArenaText.eyebrow(color: color).copyWith(
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
