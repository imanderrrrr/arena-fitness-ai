import 'package:flutter/material.dart';
import '../theme.dart';

/// Footer pegado al fondo con un solo botón "Continuar"/etc.
/// El diseño nuevo del Arena no usa el `.action-bar` translucent — el botón
/// vive en el padding bottom del Scaffold y listo.
class ActionBar extends StatelessWidget {
  final List<Widget> children;
  const ActionBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      color: ArenaTokens.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
