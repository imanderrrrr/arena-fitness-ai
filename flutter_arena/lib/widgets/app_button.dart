import 'package:flutter/material.dart';
import '../theme.dart';

enum AppButtonVariant {
  /// Naranja con glow (primary). Para "Continuar", "Empezar", etc.
  primary,
  /// Dark (carbon). Email signup.
  dark,
  /// Surface con borde. "Continuar con Google".
  surface,
  /// Texto solo. Ghost link.
  ghost,
}

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final AppButtonVariant variant;
  final bool loading;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.leading,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  ({Color bg, Color fg, Color? border, List<BoxShadow>? shadow}) _styles() {
    switch (widget.variant) {
      case AppButtonVariant.primary:
        return (
          bg: _pressed ? ArenaTokens.primaryPress : ArenaTokens.primary,
          fg: Colors.white,
          border: null,
          shadow: ArenaTokens.shadowPrimaryGlow,
        );
      case AppButtonVariant.dark:
        return (
          bg: ArenaTokens.carbon,
          fg: ArenaTokens.surface,
          border: null,
          shadow: null,
        );
      case AppButtonVariant.surface:
        return (
          bg: ArenaTokens.surface,
          fg: ArenaTokens.ink,
          border: ArenaTokens.border,
          shadow: null,
        );
      case AppButtonVariant.ghost:
        return (
          bg: Colors.transparent,
          fg: ArenaTokens.textSec,
          border: null,
          shadow: null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _styles();
    final disabled = widget.onPressed == null || widget.loading;

    return GestureDetector(
      onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: disabled ? null : widget.onPressed,
      child: Opacity(
        opacity: disabled && !widget.loading ? 0.5 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: widget.variant == AppButtonVariant.ghost ? 36 : 56,
          width: double.infinity,
          transform: Matrix4.translationValues(0, _pressed ? 1 : 0, 0),
          decoration: BoxDecoration(
            color: s.bg,
            borderRadius: BorderRadius.circular(ArenaTokens.rBtn),
            border: s.border != null ? Border.all(color: s.border!) : null,
            boxShadow: s.shadow,
          ),
          alignment: Alignment.center,
          child: widget.loading
              ? SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation(s.fg),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: 10),
                    ],
                    Text(
                      widget.label,
                      style: ArenaText.button().copyWith(color: s.fg),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
