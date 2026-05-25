import 'package:flutter/material.dart';

/// Animación de entrada estándar para todas las pantallas del app.
/// Fade-in + slide-up sutil (~12px) con curva easeOutCubic.
///
/// Si [restartKey] cambia (por ejemplo, al volver a activar un tab del
/// shell), la animación se reinicia desde 0 — útil dentro de IndexedStack
/// donde los hijos no se desmontan al cambiar de tab.
class PageEnter extends StatefulWidget {
  final Widget child;
  final Object? restartKey;
  final Duration duration;
  final Curve curve;
  final double offsetY;

  const PageEnter({
    super.key,
    required this.child,
    this.restartKey,
    this.duration = const Duration(milliseconds: 500),
    this.curve = Curves.easeOutCubic,
    this.offsetY = 12,
  });

  @override
  State<PageEnter> createState() => _PageEnterState();
}

class _PageEnterState extends State<PageEnter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late Animation<double> _t;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _t = CurvedAnimation(parent: _c, curve: widget.curve);
    // Dispara en post-frame para evitar jank en el primer build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.forward();
    });
  }

  @override
  void didUpdateWidget(PageEnter old) {
    super.didUpdateWidget(old);
    if (widget.duration != old.duration) {
      _c.duration = widget.duration;
    }
    if (widget.curve != old.curve) {
      _t = CurvedAnimation(parent: _c, curve: widget.curve);
    }
    if (widget.restartKey != old.restartKey) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (_, child) {
        final v = _t.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1 - v) * widget.offsetY),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
