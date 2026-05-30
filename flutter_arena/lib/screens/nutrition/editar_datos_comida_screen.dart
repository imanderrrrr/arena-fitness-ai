import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/meal_log_providers.dart';
import '../../providers/plan_providers.dart' show formatClientDate;
import '../../theme.dart';
import '../../widgets/app_button.dart';
import 'comida_registrada_modal.dart';
import 'meal_flow_args.dart';

/// Pantalla de corrección manual de la comida.
///
/// Arranca desde la estimación de una foto (si vino de ahí) o en blanco
/// (carga manual). Permite editar nombre, tipo de comida, macros y
/// componentes, y registra la comida vía `logCustomMeal`.
class EditarDatosComidaScreen extends ConsumerStatefulWidget {
  final EditarComidaArgs? args;
  const EditarDatosComidaScreen({super.key, this.args});

  @override
  ConsumerState<EditarDatosComidaScreen> createState() =>
      _EditarDatosComidaScreenState();
}

enum _MealType { desayuno, almuerzo, cena, snack }

class _EditarDatosComidaScreenState
    extends ConsumerState<EditarDatosComidaScreen> {
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _componentesCtrl;
  final _correccionCtrl = TextEditingController();
  int _platos = 1;
  late _MealType _tipo;
  late int _kcal;
  late int _proteina;
  late int _carbos;
  late int _grasas;
  bool _compartir = true;
  bool _saving = false;

  /// Nombre de referencia del análisis (lo que vino de la foto), para el
  /// card "RESULTADO ACTUAL". Vacío en carga manual.
  String _originName = '';

  @override
  void initState() {
    super.initState();
    // Prellenado desde la estimación de la foto, o en blanco si es manual.
    final a = widget.args?.analysis;
    _nombreCtrl = TextEditingController(text: a?.dishName ?? '');
    _componentesCtrl = TextEditingController(
      text: a == null ? '' : a.components.map((c) => c.name).join(', '),
    );
    _tipo = _mealTypeFromName(widget.args?.mealName);
    _kcal = a?.calories ?? 0;
    _proteina = a?.proteinG ?? 0;
    _carbos = a?.carbsG ?? 0;
    _grasas = a?.fatsG ?? 0;
    _originName = a?.dishName ?? '';
  }

  static _MealType _mealTypeFromName(String? name) {
    switch ((name ?? '').toLowerCase()) {
      case 'desayuno':
        return _MealType.desayuno;
      case 'cena':
        return _MealType.cena;
      case 'snack':
      case 'merienda':
        return _MealType.snack;
      default:
        return _MealType.almuerzo;
    }
  }

  /// Nombre del slot para meal_logs (capitalizado, como en el plan).
  String _mealSlotName(_MealType t) => switch (t) {
        _MealType.desayuno => 'Desayuno',
        _MealType.almuerzo => 'Almuerzo',
        _MealType.cena => 'Cena',
        _MealType.snack => 'Snack',
      };

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _componentesCtrl.dispose();
    _correccionCtrl.dispose();
    super.dispose();
  }

  String _tipoLabel(_MealType t) => switch (t) {
        _MealType.desayuno => 'desayuno',
        _MealType.almuerzo => 'almuerzo',
        _MealType.cena => 'cena',
        _MealType.snack => 'snack',
      };

  Future<void> _onGuardar() async {
    if (_saving) return;
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Poné un nombre para la comida.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Registro real: comida ad-hoc con los macros que dejó el usuario.
      await ref.read(logMealNotifierProvider.notifier).logCustomMeal(
            clientDate: formatClientDate(DateTime.now()),
            name: nombre,
            mealName: _mealSlotName(_tipo),
            calories: _kcal,
            proteinG: _proteina,
            carbsG: _carbos,
            fatsG: _grasas,
          );
      if (!mounted) return;
      setState(() => _saving = false);

      // Cierra esta pantalla y muestra el modal de confirmación encima del shell.
      await showComidaRegistradaModal(
        context,
        data: ComidaRegistrada(
          nombre: nombre,
          tipoComida: _tipoLabel(_tipo),
          calorias: _kcal,
          proteinaG: _proteina,
          carbosG: _carbos,
          grasasG: _grasas,
        ),
      );
      if (mounted) {
        // Si el usuario cierra el sheet sin elegir una CTA, volvemos a Nutrición.
        if (context.canPop()) context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No pude registrar la comida. $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(onBack: () => context.pop()),
            const SizedBox(height: 4),
            _Header(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: _SummaryCard(originName: _originName),
                    ),
                    _FieldSection(
                      label: 'Nombre de la comida',
                      child: _NameInput(controller: _nombreCtrl),
                    ),
                    _FieldSection(
                      label: 'Porción',
                      child: _PortionRow(
                        platos: _platos,
                        onChange: (v) => setState(() => _platos = v.clamp(1, 99)),
                      ),
                    ),
                    _FieldSection(
                      label: 'Tipo de comida',
                      child: _MealTypeChips(
                        active: _tipo,
                        onChange: (t) => setState(() => _tipo = t),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text('Datos nutricionales',
                                    style: ArenaText.cardTitle(size: 15)),
                              ),
                              Text(
                                'Tocá una tarjeta para editar',
                                style: ArenaText.subtitle(
                                        color: ArenaTokens.textFaint)
                                    .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _MacroCard(
                                  label: 'CALORÍAS',
                                  value: '$_kcal',
                                  unit: 'kcal',
                                  onTap: () => _editMacro(
                                      'CALORÍAS', 'kcal', _kcal, (v) => setState(() => _kcal = v)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MacroCard(
                                  label: 'PROTEÍNA',
                                  value: '$_proteina',
                                  unit: 'g',
                                  onTap: () => _editMacro(
                                      'PROTEÍNA', 'g', _proteina, (v) => setState(() => _proteina = v)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _MacroCard(
                                  label: 'CARBOS',
                                  value: '$_carbos',
                                  unit: 'g',
                                  onTap: () => _editMacro(
                                      'CARBOS', 'g', _carbos, (v) => setState(() => _carbos = v)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MacroCard(
                                  label: 'GRASAS',
                                  value: '$_grasas',
                                  unit: 'g',
                                  onTap: () => _editMacro(
                                      'GRASAS', 'g', _grasas, (v) => setState(() => _grasas = v)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _FieldSection(
                      label: 'Componentes',
                      child: _ComponentesInput(controller: _componentesCtrl),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: _HelpCard(
                        controller: _correccionCtrl,
                        shareOn: _compartir,
                        onToggle: () => setState(() => _compartir = !_compartir),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.info, size: 12, color: ArenaTokens.textSec),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Podés registrar la comida aunque no completes esta parte.',
                              style: ArenaText.subtitle().copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Footer sticky con acciones
            Container(
              color: ArenaTokens.bg,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                children: [
                  AppButton(
                    label: _saving ? 'Registrando…' : 'Guardar y registrar',
                    loading: _saving,
                    leading: _saving
                        ? null
                        : const Icon(LucideIcons.check,
                            size: 18, color: Colors.white),
                    onPressed: _saving ? null : _onGuardar,
                  ),
                  const SizedBox(height: 4),
                  AppButton(
                    label: 'Cancelar cambios',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editMacro(
    String label,
    String unit,
    int initial,
    ValueChanged<int> onSave,
  ) async {
    final ctrl = TextEditingController(text: '$initial');
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final inset = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: inset),
          child: Container(
            decoration: const BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9D0BD),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(label, style: ArenaText.eyebrow().copyWith(fontSize: 11)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    style: ArenaText.h1().copyWith(fontSize: 28),
                    decoration: InputDecoration(
                      suffixText: ' $unit',
                      suffixStyle: ArenaText.subtitle().copyWith(fontSize: 14),
                      border: const UnderlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Guardar',
                    onPressed: () {
                      final parsed = int.tryParse(ctrl.text.trim()) ?? initial;
                      Navigator.of(ctx).pop(parsed);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (result != null) onSave(result);
  }
}

// ─── Sub-widgets ────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(
                color: ArenaTokens.carbon,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.arrowLeft, size: 18, color: ArenaTokens.surface),
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: ArenaTokens.ocreTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'CORRECCIÓN',
                  style: ArenaText.eyebrow(color: ArenaTokens.ocre).copyWith(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40), // balance del back btn
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Editar datos', style: ArenaText.h1().copyWith(fontSize: 26)),
          const SizedBox(height: 6),
          Text(
            'Ajustá lo necesario antes de registrarlo.',
            style: ArenaText.subtitle().copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  /// Nombre detectado por la foto. Vacío en carga manual.
  final String originName;
  const _SummaryCard({required this.originName});

  @override
  Widget build(BuildContext context) {
    final hasOrigin = originName.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Row(
        children: [
          Container(
            width: 54, height: 54,
            decoration: BoxDecoration(
              color: ArenaTokens.inset,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(LucideIcons.utensils, size: 22, color: ArenaTokens.carbon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hasOrigin ? 'RESULTADO DETECTADO' : 'CARGA MANUAL',
                    style: ArenaText.eyebrow(color: ArenaTokens.textFaint)
                        .copyWith(fontSize: 9, letterSpacing: 1.2)),
                const SizedBox(height: 2),
                Text(hasOrigin ? originName : 'Nueva comida',
                    style: ArenaText.cardTitle(size: 14)),
                const SizedBox(height: 2),
                Text(
                  hasOrigin
                      ? 'Podés corregir lo que no coincida.'
                      : 'Completá los datos de tu comida.',
                  style: ArenaText.subtitle().copyWith(fontSize: 11, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldSection extends StatelessWidget {
  final String label;
  final Widget child;
  const _FieldSection({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: ArenaText.cardTitle(size: 13)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _NameInput extends StatelessWidget {
  final TextEditingController controller;
  const _NameInput({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: ArenaText.input().copyWith(fontSize: 14, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(LucideIcons.pencil, size: 14, color: ArenaTokens.carbon),
        ],
      ),
    );
  }
}

class _PortionRow extends StatelessWidget {
  final int platos;
  final ValueChanged<int> onChange;
  const _PortionRow({required this.platos, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final gramos = platos * 320;
    final platoStr = platos == 1 ? '1 plato' : '$platos platos';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(platoStr, style: ArenaText.cardTitle(size: 16)),
                Text('~ $gramos g',
                    style: ArenaText.subtitle(color: ArenaTokens.textFaint)
                        .copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          _CircleBtn(
            icon: LucideIcons.minus,
            bg: ArenaTokens.inset,
            iconColor: ArenaTokens.carbon,
            onTap: () => onChange(platos - 1),
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: LucideIcons.plus,
            bg: ArenaTokens.carbon,
            iconColor: ArenaTokens.surface,
            onTap: () => onChange(platos + 1),
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color iconColor;
  final VoidCallback onTap;
  const _CircleBtn({
    required this.icon,
    required this.bg,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Icon(icon, size: 14, color: iconColor),
      ),
    );
  }
}

class _MealTypeChips extends StatelessWidget {
  final _MealType active;
  final ValueChanged<_MealType> onChange;
  const _MealTypeChips({required this.active, required this.onChange});

  static const _items = [
    (_MealType.desayuno, 'Desayuno'),
    (_MealType.almuerzo, 'Almuerzo'),
    (_MealType.cena, 'Cena'),
    (_MealType.snack, 'Snack'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _Chip(
              label: _items[i].$2,
              active: _items[i].$1 == active,
              onTap: () => onChange(_items[i].$1),
            ),
          ),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? ArenaTokens.primaryTint : ArenaTokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? ArenaTokens.primary : ArenaTokens.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: ArenaText.cardTitle(
            size: 12,
            color: active ? ArenaTokens.primaryPress : ArenaTokens.ink,
          ).copyWith(fontWeight: active ? FontWeight.w800 : FontWeight.w700),
        ),
      ),
    );
  }
}

class _MacroCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final VoidCallback onTap;
  const _MacroCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArenaTokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label,
                    style: ArenaText.eyebrow().copyWith(
                      fontSize: 10,
                      letterSpacing: 1.2,
                    )),
                const Icon(LucideIcons.pencil, size: 11, color: ArenaTokens.textFaint),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: ArenaText.h1().copyWith(fontSize: 22)),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    unit,
                    style: ArenaText.subtitle().copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ComponentesInput extends StatelessWidget {
  final TextEditingController controller;
  const _ComponentesInput({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            maxLines: null,
            style: ArenaText.input().copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
            decoration: const InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 2),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Separá los ingredientes principales con coma.',
            style: ArenaText.subtitle(color: ArenaTokens.textFaint)
                .copyWith(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  final TextEditingController controller;
  final bool shareOn;
  final VoidCallback onToggle;
  const _HelpCard({
    required this.controller,
    required this.shareOn,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: ArenaTokens.ocreTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28, height: 28,
                decoration: const BoxDecoration(
                  color: ArenaTokens.carbon,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.sparkles, size: 13, color: ArenaTokens.surface),
              ),
              const SizedBox(width: 8),
              Text('Ayúdanos a mejorar', style: ArenaText.cardTitle(size: 15)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Si el resultado no era correcto, contanos qué era realmente. Esto nos ayuda a reconocer mejor comidas parecidas.',
            style: ArenaText.subtitle(color: ArenaTokens.ink)
                .copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
          ),
          const SizedBox(height: 12),
          Text(
            '¿QUÉ ERA REALMENTE?',
            style: ArenaText.eyebrow(color: ArenaTokens.ocre).copyWith(
              fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ArenaTokens.border),
            ),
            child: TextField(
              controller: controller,
              maxLines: null,
              style: ArenaText.input().copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Ej: pollo a la plancha con arroz blanco y vegetales…',
                hintStyle: ArenaText.subtitle(color: ArenaTokens.textFaint)
                    .copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 42, height: 24,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: shareOn ? ArenaTokens.carbon : ArenaTokens.textFaint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 160),
                    alignment: shareOn ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 18, height: 18,
                      decoration: const BoxDecoration(
                        color: ArenaTokens.surface,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Compartir esta corrección para mejorar futuras estimaciones',
                      style: ArenaText.cardTitle(size: 12).copyWith(height: 1.3),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      shareOn ? 'Activado' : 'Desactivado',
                      style: ArenaText.eyebrow(color: ArenaTokens.ocre)
                          .copyWith(fontSize: 10, letterSpacing: 0, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
