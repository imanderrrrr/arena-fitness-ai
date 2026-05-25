// Widgets compartidos por las 5 pantallas de onboarding (Intro + 4 steps).
// Todos siguen el diseño 1:1 del .pen — colores, radii, sombras de los tokens.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme.dart';

// ───────────────────────────────────────────────────────────────────
// SCREEN TITLE — h1 + subtitle estandar
// ───────────────────────────────────────────────────────────────────
class ScreenTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const ScreenTitle({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ArenaText.h1()),
        const SizedBox(height: 6),
        Text(subtitle, style: ArenaText.subtitle()),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// TOP BAR — back button (circle) + progress bar
// ───────────────────────────────────────────────────────────────────
class TopBar extends StatelessWidget {
  /// 0..1 — porcentaje del progress bar.
  final double progress;
  final VoidCallback? onBack;

  const TopBar({super.key, required this.progress, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onBack,
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: ArenaTokens.carbon,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              LucideIcons.arrowLeft,
              size: 18,
              color: ArenaTokens.surface,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: ArenaTokens.border,
              valueColor: const AlwaysStoppedAnimation(ArenaTokens.primary),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// SECTION LABEL — "Sexo", "Edad", etc.
// ───────────────────────────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: ArenaText.label());
  }
}

// ───────────────────────────────────────────────────────────────────
// SEGMENTED TOGGLE — para Sexo (Hombre / Mujer)
// ───────────────────────────────────────────────────────────────────
class SegmentedToggleOption<T> {
  final T value;
  final String label;
  final IconData icon;
  const SegmentedToggleOption({
    required this.value,
    required this.label,
    required this.icon,
  });
}

class SegmentedToggle<T> extends StatelessWidget {
  final List<SegmentedToggleOption<T>> options;
  final T? value;
  final ValueChanged<T> onChanged;

  const SegmentedToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: ArenaTokens.inset,
        borderRadius: BorderRadius.circular(ArenaTokens.rCard),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            Expanded(child: _SegmentTab(opt: options[i], selected: options[i].value == value, onTap: () => onChanged(options[i].value))),
            if (i < options.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _SegmentTab<T> extends StatelessWidget {
  final SegmentedToggleOption<T> opt;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentTab({required this.opt, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected ? ArenaTokens.primaryTint : ArenaTokens.inset,
          borderRadius: BorderRadius.circular(ArenaTokens.rBtn),
          border: selected ? Border.all(color: ArenaTokens.primary, width: 1.5) : null,
          boxShadow: selected ? ArenaTokens.shadowSegmentedActive : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(opt.icon, size: 17, color: selected ? ArenaTokens.primary : ArenaTokens.carbon),
            const SizedBox(width: 8),
            Text(
              opt.label,
              style: ArenaText.chipLabel(
                size: 15,
                weight: selected ? FontWeight.w800 : FontWeight.w700,
                color: selected ? ArenaTokens.ink : ArenaTokens.textSec,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// VALUE CARD — Edad / Peso / Altura (display + tap-to-edit)
// ───────────────────────────────────────────────────────────────────
class ValueCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const ValueCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 112,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          border: Border.all(color: ArenaTokens.border),
          borderRadius: BorderRadius.circular(ArenaTokens.rCard),
          boxShadow: ArenaTokens.shadowCardSoft,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: ArenaTokens.carbon,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 16, color: ArenaTokens.surface),
            ),
            const SizedBox(height: 6),
            Text(label, style: ArenaText.numberLabel().copyWith(height: 1.0)),
            const SizedBox(height: 4),
            Text(value, style: ArenaText.bigNumber().copyWith(height: 1.0)),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet con teclado numérico para editar valores (edad/peso/altura).
Future<num?> showNumberEditSheet(
  BuildContext context, {
  required String title,
  required num initialValue,
  String? unit,
  num min = 0,
  num max = 999,
  bool allowDecimal = false,
}) {
  final ctrl = TextEditingController(
    text: initialValue is double
        ? (initialValue == initialValue.toInt() ? initialValue.toInt().toString() : initialValue.toStringAsFixed(1))
        : initialValue.toString(),
  );
  return showModalBottomSheet<num>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ArenaTokens.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 16),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ArenaTokens.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Text(title, style: ArenaText.cardTitle(size: 18)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
                ),
              ],
              style: ArenaText.bigNumber().copyWith(fontSize: 28),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                suffixText: unit,
                suffixStyle: ArenaText.input(color: ArenaTokens.textSec),
                filled: true,
                fillColor: ArenaTokens.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ArenaTokens.rInput),
                  borderSide: const BorderSide(color: ArenaTokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ArenaTokens.rInput),
                  borderSide: const BorderSide(color: ArenaTokens.primary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final raw = ctrl.text.trim();
                final parsed = allowDecimal ? double.tryParse(raw) : int.tryParse(raw);
                if (parsed == null) {
                  Navigator.pop(ctx);
                  return;
                }
                final clamped = parsed.clamp(min, max);
                Navigator.pop(ctx, clamped);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: ArenaTokens.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ArenaTokens.rBtn),
                ),
                elevation: 0,
              ),
              child: Text('Listo', style: ArenaText.button()),
            ),
          ],
        ),
      ),
    ),
  );
}

// ───────────────────────────────────────────────────────────────────
// ACTIVITY CARD — Sedentario / De pie / Trabajo físico
// ───────────────────────────────────────────────────────────────────
class ActivityCardData {
  final String title;
  final String subtitle;
  final IconData icon;
  const ActivityCardData({required this.title, required this.subtitle, required this.icon});
}

class ActivityCard extends StatelessWidget {
  final ActivityCardData data;
  final bool selected;
  final VoidCallback onTap;
  const ActivityCard({super.key, required this.data, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? ArenaTokens.primaryTint : ArenaTokens.surface,
          border: Border.all(
            color: selected ? ArenaTokens.primary : ArenaTokens.border,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(ArenaTokens.rCard),
          boxShadow: selected ? ArenaTokens.shadowCardSelected : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: ArenaTokens.carbon,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(data.icon, size: 22, color: ArenaTokens.surface),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.title, style: ArenaText.cardTitle(size: 16)),
                  const SizedBox(height: 4),
                  Text(data.subtitle, style: ArenaText.cardDesc().copyWith(height: 1.25)),
                ],
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              const Icon(LucideIcons.checkCircle, size: 22, color: ArenaTokens.primary),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// ICON CARD — para grillas de chips con icono + label
// ───────────────────────────────────────────────────────────────────
class IconCardData<T> {
  final T value;
  final String label;
  final IconData icon;
  const IconCardData({required this.value, required this.label, required this.icon});
}

class IconCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  /// Altura del card. 74 para chips chicas, 92 para medianas, 104 para grandes.
  final double height;
  /// Tamaño del icono.
  final double iconSize;
  /// Padding interior.
  final EdgeInsets padding;
  /// Border radius — 16 para chips chicas, 18 para más grandes.
  final double radius;

  const IconCard({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 92,
    this.iconSize = 24,
    this.padding = const EdgeInsets.all(8),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: selected ? ArenaTokens.primaryTint : ArenaTokens.surface,
          border: Border.all(
            color: selected ? ArenaTokens.primary : ArenaTokens.border,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: selected ? ArenaTokens.shadowCardSelected : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: iconSize, color: selected ? ArenaTokens.primary : ArenaTokens.carbon),
            const SizedBox(height: 7),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: ArenaText.chipLabel(
                  weight: selected ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// OTROS BAR — botón "Otros" full-width con pencil
// ───────────────────────────────────────────────────────────────────
class OtrosBar extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final String label;
  const OtrosBar({super.key, required this.selected, required this.onTap, this.label = 'Otros'});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? ArenaTokens.primaryTint : ArenaTokens.surface,
          border: Border.all(
            color: selected ? ArenaTokens.primary : ArenaTokens.border,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(ArenaTokens.rCard),
          boxShadow: ArenaTokens.shadowCardSoft,
        ),
        child: Row(
          children: [
            Icon(LucideIcons.pencil, size: 22, color: selected ? ArenaTokens.primary : ArenaTokens.carbon),
            const SizedBox(width: 12),
            Text(
              label,
              style: ArenaText.chipLabel(
                size: 14,
                weight: selected ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// CHECK ROW + LIST — Step 2 chequeo de salud
// ───────────────────────────────────────────────────────────────────
class CheckRow extends StatelessWidget {
  final String label;
  final bool checked;
  final VoidCallback onTap;
  const CheckRow({super.key, required this.label, required this.checked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: checked ? ArenaTokens.carbon : ArenaTokens.surface,
                border: Border.all(color: ArenaTokens.carbon, width: 1.5),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: checked
                  ? const Icon(LucideIcons.check, size: 18, color: ArenaTokens.surface)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: ArenaText.chipLabel(
                  size: 16,
                  weight: checked ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CheckListCard extends StatelessWidget {
  final List<Widget> rows;
  const CheckListCard({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      children.add(rows[i]);
      if (i < rows.length - 1) {
        children.add(Container(height: 1, color: ArenaTokens.inset));
      }
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 20),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(ArenaTokens.rCard),
        boxShadow: ArenaTokens.shadowCardSoft,
      ),
      child: Column(children: children),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// TEXT INPUT CARD — input simple (Step 4 nickname)
// ───────────────────────────────────────────────────────────────────
class TextInputCard extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final int? maxLines;
  final TextInputType? keyboardType;
  final double height;

  const TextInputCard({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
    this.height = 58,
  });

  @override
  Widget build(BuildContext context) {
    final isMulti = (maxLines ?? 1) > 1;
    return Container(
      constraints: BoxConstraints(minHeight: height),
      padding: EdgeInsets.symmetric(
        horizontal: 18,
        vertical: isMulti ? 14 : 0,
      ),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(ArenaTokens.rCard),
      ),
      alignment: isMulti ? Alignment.topLeft : Alignment.centerLeft,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: maxLines,
        keyboardType: keyboardType,
        cursorColor: ArenaTokens.primary,
        style: ArenaText.input(),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: ArenaText.input(color: ArenaTokens.textFaint),
          border: InputBorder.none,
          isCollapsed: true,
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// NOTE INPUT CARD — Step 3 "Notas para tu coach" + Step 4 "Escribí tu objetivo"
// ───────────────────────────────────────────────────────────────────
class NoteInputCard extends StatelessWidget {
  final String title;
  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  const NoteInputCard({
    super.key,
    required this.title,
    required this.hint,
    this.icon = LucideIcons.pencil,
    this.controller,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(ArenaTokens.rCardLg),
        boxShadow: ArenaTokens.shadowCardSoft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ArenaTokens.carbon,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: ArenaTokens.surface),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ArenaText.chipLabel(size: 13, weight: FontWeight.w800)),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  onChanged: onChanged,
                  maxLines: null,
                  minLines: 3,
                  cursorColor: ArenaTokens.primary,
                  style: ArenaText.input(),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: ArenaText.input(color: ArenaTokens.textFaint).copyWith(height: 1.35),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────
// DAYS SELECTOR — 2, 3, 4, 5, 6
// ───────────────────────────────────────────────────────────────────
class DaysSelector extends StatelessWidget {
  final int? value;
  final ValueChanged<int> onChanged;
  const DaysSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final d in const [2, 3, 4, 5, 6]) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 46,
                decoration: BoxDecoration(
                  color: value == d ? ArenaTokens.primary : ArenaTokens.surface,
                  border: value == d
                      ? null
                      : Border.all(color: ArenaTokens.border),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$d',
                  style: ArenaText.cardTitle(
                    size: 16,
                    color: value == d ? Colors.white : ArenaTokens.carbon,
                  ),
                ),
              ),
            ),
          ),
          if (d != 6) const SizedBox(width: 8),
        ],
      ],
    );
  }
}
