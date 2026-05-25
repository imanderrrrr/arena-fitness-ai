import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/meal_recipe.dart';
import '../../providers/meal_log_providers.dart';
import '../../providers/meal_providers.dart';
import '../../providers/plan_providers.dart' show formatClientDate;
import '../../theme.dart';

/// Detalle de una receta del catálogo — implementa el frame `D1qtB`
/// "Meal Detail Screen" del Pencil.
///
/// Composición:
///   1. Top Bar: back circular negro + pill "SUGERENCIA DEL COACH" + bookmark outline.
///   2. Recipe Header: tag pill ("DESAYUNO") · kcal · min + título + descripción.
///   3. Summary: 4 cards (KCAL en negro + proteína + carbos + grasas).
///   4. Ingredientes: card único con bullet + nombre + cantidad por item.
///   5. Preparación: cards individuales numerados con paso.
///   6. Nota del coach: card cream con badge "COACH" + tip personalizado.
///   7. Acciones: botón naranja "Registrar esta comida" + outline "Guardar receta".
class MealDetailScreen extends ConsumerWidget {
  final String? recipeId;
  final String? mealName;

  const MealDetailScreen({super.key, this.recipeId, this.mealName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = (recipeId ?? '').trim();
    if (id.isEmpty) {
      return const _MissingRecipeId();
    }

    final recipeAsync = ref.watch(mealRecipeByIdProvider(id));

    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: recipeAsync.when(
          loading: () => Column(
            children: [
              _TopBar(id: id, isSaved: false, saving: false),
              const Expanded(child: _LoadingBody()),
            ],
          ),
          error: (e, _) => Column(
            children: [
              _TopBar(id: id, isSaved: false, saving: false),
              Expanded(
                child: _ErrorBody(
                  message: e.toString(),
                  onRetry: () =>
                      ref.invalidate(mealRecipeByIdProvider(id)),
                ),
              ),
            ],
          ),
          data: (recipe) => _RecipeContent(
            recipe: recipe,
            recipeId: id,
            mealName: mealName,
          ),
        ),
      ),
    );
  }
}

// ─── Layout principal con contenido scrolleable + acciones sticky ──

class _RecipeContent extends ConsumerWidget {
  final MealRecipe recipe;
  final String recipeId;
  final String? mealName;
  const _RecipeContent({
    required this.recipe,
    required this.recipeId,
    required this.mealName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saveState = ref.watch(saveRecipeNotifierProvider(recipeId));
    final saving = saveState is AsyncLoading;
    final mealStyle = _styleFor(mealName);

    return Column(
      children: [
        _TopBar(
          id: recipeId,
          isSaved: recipe.isSaved,
          saving: saving,
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RecipeHeader(
                  recipe: recipe,
                  mealStyle: mealStyle,
                ),
                _SummaryRow(recipe: recipe),
                _IngredientesSection(ingredients: recipe.ingredients),
                _PreparacionSection(
                  steps: recipe.steps,
                  prepMinutes: recipe.prepMinutes,
                ),
                if (recipe.coachTip.isNotEmpty)
                  _CoachNote(message: recipe.coachTip),
              ],
            ),
          ),
        ),
        _ActionsFooter(
          recipeId: recipeId,
          isSaved: recipe.isSaved,
          saving: saving,
          mealName: mealName ?? 'comida',
        ),
      ],
    );
  }
}

// ─── Top Bar ──────────────────────────────────────────────────────

class _TopBar extends ConsumerWidget {
  final String id;
  final bool isSaved;
  final bool saving;
  const _TopBar({
    required this.id,
    required this.isSaved,
    required this.saving,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Back button circular negro
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFF1E1A16),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.arrowLeft,
                size: 18,
                color: Color(0xFFFBF9F5),
              ),
            ),
          ),
          const Spacer(),
          // Pill central "SUGERENCIA DEL COACH"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEFE3CC),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'SUGERENCIA DEL COACH',
              style: ArenaText.eyebrow(color: const Color(0xFFA6753A)).copyWith(
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          // Save button circular outline
          GestureDetector(
            onTap: saving ? null : () => _toggleSave(context, ref, id, isSaved),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSaved
                    ? const Color(0xFF1E1A16)
                    : ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF1E1A16),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.bookmark,
                size: 17,
                color: isSaved
                    ? const Color(0xFFFBF9F5)
                    : const Color(0xFF1E1A16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleSave(
    BuildContext context,
    WidgetRef ref,
    String recipeId,
    bool isSaved,
  ) async {
    final notifier = ref.read(saveRecipeNotifierProvider(recipeId).notifier);
    try {
      if (isSaved) {
        await notifier.unsave();
      } else {
        await notifier.save();
      }
    } catch (e) {
      if (context.mounted) {
        _toast(context, 'Error: ${_short(e)}');
      }
    }
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

String _short(Object e) {
  final s = e.toString();
  return s.substring(0, s.length.clamp(0, 80));
}

// ─── Recipe Header (tag row + título + descripción) ───────────────

class _RecipeHeader extends StatelessWidget {
  final MealRecipe recipe;
  final _MealStyle mealStyle;
  const _RecipeHeader({required this.recipe, required this.mealStyle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pill del tipo de comida (DESAYUNO, ALMUERZO, etc.)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1A16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  mealStyle.tag,
                  style: ArenaText.eyebrow(color: const Color(0xFFFBF9F5))
                      .copyWith(
                    fontSize: 9,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _Dot(),
              const SizedBox(width: 6),
              Text(
                '${recipe.calories} kcal',
                style: ArenaText.cardTitle(
                  size: 12,
                  color: ArenaTokens.textSec,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              _Dot(),
              const SizedBox(width: 6),
              Text(
                '${recipe.prepMinutes} min',
                style: ArenaText.cardTitle(
                  size: 12,
                  color: ArenaTokens.textSec,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            recipe.title,
            style: ArenaText.h1().copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          if (mealStyle.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              mealStyle.description,
              style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      '·',
      style: ArenaText.cardTitle(size: 12, color: ArenaTokens.textFaint)
          .copyWith(fontWeight: FontWeight.w700),
    );
  }
}

// ─── Summary row: KCAL negro + 3 macros outline ───────────────────

class _SummaryRow extends StatelessWidget {
  final MealRecipe recipe;
  const _SummaryRow({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _SummaryCard(
                value: '${recipe.calories}',
                label: 'KCAL',
                dark: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryCard(
                value: '${recipe.proteinG}g',
                label: 'PROTEÍNA',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryCard(
                value: '${recipe.carbsG}g',
                label: 'CARBOS',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryCard(
                value: '${recipe.fatsG}g',
                label: 'GRASAS',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String value;
  final String label;
  final bool dark;
  const _SummaryCard({
    required this.value,
    required this.label,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E1A16) : ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: dark
            ? null
            : Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: ArenaText.h1(
              color: dark ? const Color(0xFFFBF9F5) : const Color(0xFF221C16),
            ).copyWith(
              fontSize: dark ? 22 : 18,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: ArenaText.eyebrow(
              color: dark ? const Color(0xFFA39B8B) : ArenaTokens.textSec,
            ).copyWith(
              fontSize: 9,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Ingredientes ─────────────────────────────────────────────────

class _IngredientesSection extends StatelessWidget {
  final List<MealIngredient> ingredients;
  const _IngredientesSection({required this.ingredients});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Ingredientes',
                style: ArenaText.h1().copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${ingredients.length} elementos',
                  style: ArenaText.cardTitle(
                    size: 11,
                    color: ArenaTokens.textFaint,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ArenaTokens.border, width: 1),
            ),
            child: Column(
              children: [
                for (var i = 0; i < ingredients.length; i++) ...[
                  if (i > 0)
                    Container(
                      height: 1,
                      color: const Color(0xFFEDE7DB),
                    ),
                  _IngredientRow(
                    ingredient: ingredients[i],
                    isLast: i == ingredients.length - 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  final MealIngredient ingredient;
  final bool isLast;
  const _IngredientRow({required this.ingredient, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final qty = ingredient.quantity.trim();
    final lower = qty.toLowerCase();
    final isOptional = lower.contains('opcional') || lower.contains('a gusto');

    final qtyText = qty.isEmpty ? '—' : qty;
    final qtyStyle = ArenaText.cardTitle(
      size: 12,
      color: isOptional
          ? const Color(0xFFA6753A)
          : ArenaTokens.textSec,
    ).copyWith(fontWeight: FontWeight.w700);

    // Si el qty es largo (>22 chars), apilamos verticalmente — nombre arriba
    // en negrita, cantidad debajo en gris. Si es corto, mantenemos el layout
    // horizontal del diseño Pencil con name a la izquierda y qty alineado
    // a la derecha.
    final isLongQty = qty.length > 22;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: isOptional
                    ? ArenaTokens.textFaint
                    : const Color(0xFF1E1A16),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: isLongQty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ingredient.name,
                        style: ArenaText.cardTitle(size: 14).copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        qtyText,
                        style: qtyStyle,
                      ),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          ingredient.name,
                          style: ArenaText.cardTitle(size: 14).copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          qtyText,
                          style: qtyStyle,
                          textAlign: TextAlign.right,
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

// ─── Preparación ──────────────────────────────────────────────────

class _PreparacionSection extends StatelessWidget {
  final List<String> steps;
  final int prepMinutes;
  const _PreparacionSection({
    required this.steps,
    required this.prepMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Preparación',
                style: ArenaText.h1().copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${steps.length} pasos · $prepMinutes min',
                  style: ArenaText.cardTitle(
                    size: 11,
                    color: ArenaTokens.textFaint,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 8),
              child: _StepCard(number: i + 1, text: steps[i]),
            ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final int number;
  final String text;
  const _StepCard({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Color(0xFF1E1A16),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: ArenaText.cardTitle(
                size: 13,
                color: const Color(0xFFFBF9F5),
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: ArenaText.cardTitle(size: 14).copyWith(
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nota del coach ───────────────────────────────────────────────

class _CoachNote extends StatelessWidget {
  final String message;
  const _CoachNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF4E0D2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'NOTA DEL COACH',
                  style: ArenaText.eyebrow(color: const Color(0xFF1E1A16))
                      .copyWith(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1A16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'COACH',
                    style: ArenaText.eyebrow(color: const Color(0xFFFBF9F5))
                        .copyWith(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: ArenaText.cardTitle(
                size: 14,
                color: const Color(0xFF1E1A16),
              ).copyWith(fontWeight: FontWeight.w700, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Footer sticky con acciones ───────────────────────────────────

class _ActionsFooter extends ConsumerWidget {
  final String recipeId;
  final bool isSaved;
  final bool saving;
  final String mealName;
  const _ActionsFooter({
    required this.recipeId,
    required this.isSaved,
    required this.saving,
    required this.mealName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      color: ArenaTokens.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Primary "Registrar esta comida"
          _LogMealButton(
            recipeId: recipeId,
            mealName: mealName,
          ),
          const SizedBox(height: 12),
          // Secondary outline "Guardar receta" / "Quitar de favoritos"
          GestureDetector(
            onTap: saving
                ? null
                : () => _toggleSave(context, ref, recipeId, isSaved),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF1E1A16),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSaved ? LucideIcons.bookmarkMinus : LucideIcons.bookmark,
                    size: 15,
                    color: const Color(0xFF1E1A16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    saving
                        ? (isSaved ? 'Quitando…' : 'Guardando…')
                        : (isSaved ? 'Quitar de favoritos' : 'Guardar receta'),
                    style: ArenaText.cardTitle(size: 14).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleSave(
    BuildContext context,
    WidgetRef ref,
    String id,
    bool isSaved,
  ) async {
    final notifier = ref.read(saveRecipeNotifierProvider(id).notifier);
    try {
      if (isSaved) {
        await notifier.unsave();
        if (context.mounted) _toast(context, 'Quitada de favoritos');
      } else {
        await notifier.save();
        if (context.mounted) _toast(context, 'Receta guardada');
      }
    } catch (e) {
      if (context.mounted) _toast(context, 'Error: ${_short(e)}');
    }
  }
}

/// Botón primario "Registrar esta comida". Llama a la mutation `logMeal`
/// (snapshot de macros del catálogo) e invalida los providers de día +
/// recomendaciones. Muestra estado de loading mientras se procesa.
class _LogMealButton extends ConsumerStatefulWidget {
  final String recipeId;
  final String? mealName;
  const _LogMealButton({required this.recipeId, required this.mealName});

  @override
  ConsumerState<_LogMealButton> createState() => _LogMealButtonState();
}

class _LogMealButtonState extends ConsumerState<_LogMealButton> {
  bool _loading = false;

  Future<void> _onTap() async {
    if (_loading) return;
    setState(() => _loading = true);
    final notifier = ref.read(logMealNotifierProvider.notifier);
    try {
      await notifier.logMeal(
        clientDate: formatClientDate(DateTime.now()),
        recipeId: widget.recipeId,
        mealName: widget.mealName,
      );
      if (!mounted) return;
      _toast(context, 'Comida registrada ✓');
      // Navega de vuelta al tab Nutrición para que el usuario vea
      // calorías/macros actualizados.
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast(context, 'No pude registrar: ${_short(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _loading ? null : _onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: _loading
              ? ArenaTokens.primary.withValues(alpha: 0.6)
              : ArenaTokens.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _loading
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x5CE0561F),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: _loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.check, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Registrar esta comida',
                    style: ArenaText.button().copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── Helpers ───────────────────────────────────────────────────────

class _MealStyle {
  final String tag;
  final String description;
  const _MealStyle({required this.tag, required this.description});
}

_MealStyle _styleFor(String? mealName) {
  final n = (mealName ?? '').toLowerCase();
  if (n.contains('desayuno')) {
    return const _MealStyle(
      tag: 'DESAYUNO',
      description:
          'Una opción rápida para empezar el día con energía y buena base de proteína.',
    );
  }
  if (n.contains('almuerzo')) {
    return const _MealStyle(
      tag: 'ALMUERZO',
      description: 'Una comida completa para sostener la tarde sin caer pesado.',
    );
  }
  if (n.contains('merienda')) {
    return const _MealStyle(
      tag: 'MERIENDA',
      description: 'Una recarga ligera para llegar bien a la cena.',
    );
  }
  if (n.contains('cena')) {
    return const _MealStyle(
      tag: 'CENA',
      description: 'Un cierre liviano pero suficiente antes de descansar.',
    );
  }
  if (n.contains('snack')) {
    return const _MealStyle(
      tag: 'SNACK',
      description: 'Una opción simple para evitar el bajón entre comidas.',
    );
  }
  return const _MealStyle(tag: 'COMIDA', description: '');
}

// ─── Estados auxiliares ───────────────────────────────────────────

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: ArenaTokens.primary),
          const SizedBox(height: 14),
          Text(
            'Cargando receta…',
            style: ArenaText.subtitle().copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'No pude generar la receta',
            style: ArenaText.cardTitle(size: 16, color: ArenaTokens.danger),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: ArenaText.subtitle().copyWith(fontSize: 12),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF1E1A16),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                'Reintentar',
                style: ArenaText.cardTitle(size: 14).copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingRecipeId extends StatelessWidget {
  const _MissingRecipeId();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArenaTokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E1A16),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: Color(0xFFFBF9F5),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Falta especificar qué receta ver',
                style: ArenaText.cardTitle(size: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'Volvé a Nutrición y tocá una receta.',
                style: ArenaText.subtitle().copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
