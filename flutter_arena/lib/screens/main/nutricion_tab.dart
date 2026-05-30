import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/day_nutrition.dart';
import '../../data/meal/recipe_summary.dart';
import '../../data/plan/plan.dart';
import '../../providers/meal_log_providers.dart';
import '../../providers/meal_providers.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';

/// Tab "Nutrición" — implementa el frame `u9wVj` "Nutrition Screen" del Pencil.
///
/// Secciones:
///   1. Header "Nutrición" + "Tu alimentación · día" + botón circular search.
///   2. Card grande "Calorías de hoy" con badge "EN OBJETIVO" + valor +
///      barra de progreso + "Te quedan X kcal · %".
///   3. Macros del día: 3 cards (PROTEÍNA, CARBOS, GRASAS) con valor + barra.
///   4. Coach card cream con badge "COACH" + recomendación del día.
///   5. Lista de comidas del plan con pill por tipo, título, descripción y kcal.
///   6. Acciones: botón "Registrar comida" + "Ver sugerencias" + link "Ver plan semanal".
class NutricionTab extends ConsumerWidget {
  const NutricionTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);
    final plan = planAsync.valueOrNull;
    final nutrition = plan?.data?.nutrition;
    final today = plan?.data?.today;
    final todayAsync = ref.watch(todayNutritionProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(currentPlanWithTodayProvider);
        ref.invalidate(todayNutritionProvider);
        ref.invalidate(recipesForRemainingProvider);
      },
      color: ArenaTokens.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _NutricionHeader(dayLabel: today?.day),
          // ─── Calorías de hoy ─────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: planAsync.when(
              loading: () => const _CaloriasSkeleton(),
              error: (e, _) => _ErrorCard(message: e.toString()),
              data: (_) => _CaloriasCard(
                nutrition: nutrition,
                day: todayAsync.valueOrNull,
              ),
            ),
          ),
          // ─── Macros del día ──────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: _MacrosSection(
              nutrition: nutrition,
              day: todayAsync.valueOrNull,
            ),
          ),
          // ─── Coach card ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: _CoachCard(
              message: _coachMessageFor(plan),
            ),
          ),
          // ─── Sugerencias para hoy (per meal slot) ────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: _ComidasSection(nutrition: nutrition),
          ),
          // ─── Para terminar el día (según lo que falta) ───
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: _ParaTerminarSection(day: todayAsync.valueOrNull),
          ),
          // ─── Acciones ────────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: _ActionsSection(),
          ),
        ],
      ),
    );
  }

  String _coachMessageFor(Plan? plan) {
    final tip = plan?.data?.coach.currentTip();
    if (tip != null && tip.isNotEmpty) return tip;
    return 'Hoy priorizá proteína y comé tranquilo, sin culpas.';
  }
}

// ─── Header ──────────────────────────────────────────────

class _NutricionHeader extends StatelessWidget {
  final String? dayLabel;
  const _NutricionHeader({this.dayLabel});

  @override
  Widget build(BuildContext context) {
    final day = (dayLabel ?? '').toLowerCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nutrición',
                  style: ArenaText.h1().copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  day.isEmpty
                      ? 'Tu alimentación de hoy'
                      : 'Tu alimentación · $day',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/nutrition/buscar'),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.search,
                size: 18,
                color: ArenaTokens.carbon,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Calorías de hoy ─────────────────────────────────────

class _CaloriasCard extends StatelessWidget {
  final PlanNutrition? nutrition;

  /// Estado real del día (suma de meal_logs vs target). Si todavía no cargó,
  /// el card muestra 0 consumido + target del plan.
  final DayNutrition? day;
  const _CaloriasCard({required this.nutrition, this.day});

  @override
  Widget build(BuildContext context) {
    if (nutrition == null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ArenaTokens.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sin plan nutricional',
              style: ArenaText.cardTitle(size: 15)
                  .copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Generá tu plan desde el onboarding para ver tus calorías diarias.',
              style: ArenaText.subtitle().copyWith(fontSize: 13),
            ),
          ],
        ),
      );
    }

    final target = day?.caloriesTarget != null && day!.caloriesTarget > 0
        ? day!.caloriesTarget
        : nutrition!.dailyCalories;
    final consumed = day?.caloriesConsumed ?? 0;
    final remaining = day?.caloriesRemaining ?? target;
    final pct = target == 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);
    final pctLabel = (pct * 100).round();
    final onTrack = pct >= 0.5 && pct <= 1.05;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B221C16),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CALORÍAS DE HOY',
                style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1A16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      onTrack ? Icons.check : Icons.access_time,
                      size: 11,
                      color: const Color(0xFFFBF9F5),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      onTrack ? 'EN OBJETIVO' : 'EN PROGRESO',
                      style: ArenaText.eyebrow(
                        color: const Color(0xFFFBF9F5),
                      ).copyWith(
                        fontSize: 9,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatNumber(consumed),
                style: ArenaText.h1().copyWith(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '/ ${_formatNumber(target)} kcal',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              backgroundColor: const Color(0xFFEDE7DB),
              valueColor: const AlwaysStoppedAnimation(ArenaTokens.primary),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Te quedan $remaining kcal',
                style: ArenaText.cardTitle(size: 13).copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '$pctLabel%',
                style: ArenaText.cardTitle(
                  size: 12,
                  color: const Color(0xFFA6753A),
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatNumber(int n) {
    // 1450 → "1,450"
    final str = n.toString();
    if (str.length <= 3) return str;
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
      buf.write(str[i]);
    }
    return buf.toString();
  }
}

// ─── Macros del día ──────────────────────────────────────

class _MacrosSection extends StatelessWidget {
  final PlanNutrition? nutrition;
  final DayNutrition? day;
  const _MacrosSection({required this.nutrition, this.day});

  @override
  Widget build(BuildContext context) {
    if (nutrition == null) return const SizedBox.shrink();

    // Targets: priorizo el target devuelto por el backend (siempre la fuente
    // de verdad), con fallback al plan si todavía no cargó.
    final proteinTarget = (day?.proteinTarget ?? 0) > 0
        ? day!.proteinTarget
        : nutrition!.proteinG;
    final carbsTarget = (day?.carbsTarget ?? 0) > 0
        ? day!.carbsTarget
        : nutrition!.carbsG;
    final fatsTarget = (day?.fatsTarget ?? 0) > 0
        ? day!.fatsTarget
        : nutrition!.fatsG;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Macros del día',
              style: ArenaText.h1().copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Tu reparto diario',
              style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
                fontSize: 11,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MacroCard(
                label: 'PROTEÍNA',
                value: day?.proteinConsumed ?? 0,
                target: proteinTarget,
                unit: 'g',
                barColor: Color(0xFF1E1A16),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MacroCard(
                label: 'CARBOS',
                value: day?.carbsConsumed ?? 0,
                target: carbsTarget,
                unit: 'g',
                barColor: ArenaTokens.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MacroCard(
                label: 'GRASAS',
                value: day?.fatsConsumed ?? 0,
                target: fatsTarget,
                unit: 'g',
                barColor: Color(0xFFA6753A),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MacroCard extends StatelessWidget {
  final String label;
  final int value;
  final int target;
  final String unit;
  final Color barColor;
  const _MacroCard({
    required this.label,
    required this.value,
    required this.target,
    required this.unit,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = target == 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: ArenaText.eyebrow(color: ArenaTokens.textSec).copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$value',
                style: ArenaText.h1().copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '/$target$unit',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: const Color(0xFFEDE7DB),
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Coach card ──────────────────────────────────────────

class _CoachCard extends StatelessWidget {
  final String message;
  const _CoachCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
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
                'RECOMENDACIÓN DE HOY',
                style: ArenaText.eyebrow(color: const Color(0xFF1E1A16))
                    .copyWith(
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          const SizedBox(height: 12),
          Text(
            message,
            style: ArenaText.cardTitle(size: 14, color: const Color(0xFF1E1A16))
                .copyWith(fontWeight: FontWeight.w700, height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ─── Sugerencias para hoy ────────────────────────────────
//
// Renderiza una card por cada comida del plan, mostrando la PRIMERA receta
// del catálogo (recipes_catalog) que matchee con el target de calorías
// y filtre las alergias del usuario. Sin fallback a datos mock: si el
// catálogo está vacío, mostramos un estado vacío explícito.

class _ComidasSection extends ConsumerWidget {
  final PlanNutrition? nutrition;
  const _ComidasSection({required this.nutrition});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = nutrition?.meals ?? const <PlanMeal>[];
    if (meals.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Sugerencias para hoy',
                style: ArenaText.h1().copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/nutrition/sugerencias'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ver más',
                    style: ArenaText.cardTitle(
                      size: 11,
                      color: ArenaTokens.textSec,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 13,
                    color: ArenaTokens.textSec,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Del catálogo, según tu plan',
          style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < meals.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == meals.length - 1 ? 0 : 8),
            child: _MealCard(meal: meals[i]),
          ),
      ],
    );
  }
}

class _MealCard extends ConsumerWidget {
  final PlanMeal meal;
  const _MealCard({required this.meal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = _MealCard.styleFor(meal.name);
    final recipesAsync = ref.watch(recipesForMealProvider(
      RecipesForMealArgs(
        mealName: meal.name,
        targetCalories: meal.calories,
        limit: 1,
      ),
    ));

    final args = RecipesForMealArgs(
      mealName: meal.name,
      targetCalories: meal.calories,
      limit: 1,
    );

    return recipesAsync.when(
      loading: () => _MealCardShell(
        meal: meal,
        style: style,
        onTap: null,
        child: const _MealCardSkeleton(),
      ),
      // En error: tap reintenta la query (no navega a una pantalla rota).
      error: (_, __) => _MealCardShell(
        meal: meal,
        style: style,
        onTap: () => ref.invalidate(recipesForMealProvider(args)),
        child: const _MealCardRetry(),
      ),
      data: (recipes) {
        final first = recipes.firstOrNull;
        if (first == null) {
          // En empty: no tappable. Mensaje claro de que no hay match en el
          // catálogo (no es un error de red, es que el rango no encaja).
          return _MealCardShell(
            meal: meal,
            style: style,
            onTap: null,
            child: const _MealCardEmpty(
              label:
                  'Sin recetas en el catálogo para este rango de calorías.',
            ),
          );
        }
        return _MealCardShell(
          meal: meal,
          style: style,
          onTap: () {
            final qs = Uri(queryParameters: {
              'recipeId': first.id,
              'mealName': meal.name,
            }).query;
            context.push('/nutrition/detalle?$qs');
          },
          child: _MealCardRecipeBody(recipe: first),
        );
      },
    );
  }

  static _MealStyle styleFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('desayuno')) {
      return const _MealStyle(
        pillBg: Color(0xFF1E1A16),
        pillFg: Color(0xFFFBF9F5),
        time: '08:00',
      );
    }
    if (n.contains('almuerzo')) {
      return const _MealStyle(
        pillBg: Color(0xFFF4E0D2),
        pillFg: Color(0xFFC4481A),
        time: '13:00',
      );
    }
    if (n.contains('merienda')) {
      return const _MealStyle(
        pillBg: Color(0xFFEFE3CC),
        pillFg: Color(0xFFA6753A),
        time: '17:00',
      );
    }
    if (n.contains('cena')) {
      return const _MealStyle(
        pillBg: Color(0xFF1E1A16),
        pillFg: Color(0xFFFBF9F5),
        time: '20:30',
      );
    }
    return const _MealStyle(
      pillBg: Color(0xFFEFE3CC),
      pillFg: Color(0xFFA6753A),
      time: '17:00',
    );
  }
}

// Container compartido por loading/error/data — pill + header + cuerpo variable
class _MealCardShell extends StatelessWidget {
  final PlanMeal meal;
  final _MealStyle style;
  final VoidCallback? onTap;
  final Widget child;
  const _MealCardShell({
    required this.meal,
    required this.style,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArenaTokens.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Flexible + ellipsis: los nombres de comida del plan pueden
                // ser largos ("MERIENDA: SNACK POST-ENTRENO O MEDIA TARDE").
                // Sin esto el pill empuja el "~kcal" fuera y desborda el Row.
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: style.pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${meal.name.toUpperCase()} · ${style.time}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ArenaText.eyebrow(color: style.pillFg).copyWith(
                        fontSize: 9,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '~${meal.calories} kcal',
                  style: ArenaText.cardTitle(size: 13).copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _MealCardRecipeBody extends StatelessWidget {
  final RecipeSummary recipe;
  const _MealCardRecipeBody({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.title,
          style: ArenaText.cardTitle(size: 15).copyWith(
            fontWeight: FontWeight.w800,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '${recipe.calories} kcal · ${recipe.prepMinutes} min · '
          '${recipe.proteinG}g P / ${recipe.carbsG}g C / ${recipe.fatsG}g G',
          style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _MealCardSkeleton extends StatelessWidget {
  const _MealCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 14,
          width: double.infinity,
          decoration: BoxDecoration(
            color: ArenaTokens.border.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 11,
          width: 180,
          decoration: BoxDecoration(
            color: ArenaTokens.border.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}

/// Card de "reintentar" — tap del shell invalida el provider para
/// volver a pedir las recetas. Visualmente sutil con un ícono refresh.
class _MealCardRetry extends StatelessWidget {
  const _MealCardRetry();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          LucideIcons.refreshCw,
          size: 13,
          color: ArenaTokens.textSec,
        ),
        const SizedBox(width: 6),
        Text(
          'Tocá para reintentar',
          style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _MealCardEmpty extends StatelessWidget {
  final String label;
  const _MealCardEmpty({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
    );
  }
}

class _MealStyle {
  final Color pillBg;
  final Color pillFg;
  final String time;
  const _MealStyle({
    required this.pillBg,
    required this.pillFg,
    required this.time,
  });
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

// ─── Para terminar el día ────────────────────────────────
//
// Sección que aparece debajo de "Sugerencias para hoy" y muestra recetas
// recomendadas para CERRAR el día según los macros que le faltan al user
// (target - logs de hoy). Se actualiza automáticamente cada vez que el
// usuario registra una comida nueva.

class _ParaTerminarSection extends ConsumerWidget {
  final DayNutrition? day;
  const _ParaTerminarSection({required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(recipesForRemainingProvider);

    // Si el usuario todavía no registró ninguna comida, no tiene sentido
    // mostrar "para terminar" — la sección Sugerencias para hoy ya cubre.
    if (day == null || day!.logs.isEmpty) {
      return const SizedBox.shrink();
    }

    final remainingKcal = day!.caloriesRemaining;
    final remainingProtein = day!.proteinRemaining;
    final subtitle = remainingKcal > 0
        ? 'Te quedan $remainingKcal kcal · ${remainingProtein}g proteína'
        : 'Ya cumpliste el objetivo — opciones livianas';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Para terminar el día',
          style: ArenaText.h1().copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        recipesAsync.when(
          loading: () => const _ParaTerminarLoading(),
          error: (e, _) => Text(
            'No pude cargar recomendaciones.',
            style: ArenaText.subtitle(color: ArenaTokens.textSec)
                .copyWith(fontSize: 12),
          ),
          data: (recipes) {
            if (recipes.isEmpty) {
              return Text(
                'Sin recetas que se ajusten al rango que te falta.',
                style: ArenaText.subtitle(color: ArenaTokens.textSec)
                    .copyWith(fontSize: 12),
              );
            }
            return Column(
              children: [
                for (var i = 0; i < recipes.length; i++)
                  Padding(
                    padding:
                        EdgeInsets.only(bottom: i == recipes.length - 1 ? 0 : 8),
                    child: _RemainingRecipeCard(recipe: recipes[i]),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ParaTerminarLoading extends StatelessWidget {
  const _ParaTerminarLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 2; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == 1 ? 0 : 8),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
            ),
          ),
      ],
    );
  }
}

class _RemainingRecipeCard extends StatelessWidget {
  final RecipeSummary recipe;
  const _RemainingRecipeCard({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final qs = Uri(queryParameters: {
          'recipeId': recipe.id,
        }).query;
        context.push('/nutrition/detalle?$qs');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArenaTokens.border, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: ArenaText.cardTitle(size: 14).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${recipe.calories} kcal · ${recipe.prepMinutes} min · '
                    '${recipe.proteinG}g P / ${recipe.carbsG}g C / ${recipe.fatsG}g G',
                    style: ArenaText.subtitle(color: ArenaTokens.textSec)
                        .copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: ArenaTokens.textSec,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Acciones ────────────────────────────────────────────

class _ActionsSection extends StatelessWidget {
  const _ActionsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Botón naranja primario
        GestureDetector(
          onTap: () => context.push('/nutrition/registrar'),
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              color: ArenaTokens.primary,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x5CE0561F),
                  blurRadius: 22,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.plus, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  'Registrar comida',
                  style: ArenaText.button().copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Botón outline secundario
        GestureDetector(
          onTap: () => context.push('/nutrition/sugerencias'),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: ArenaTokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1E1A16), width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              'Ver sugerencias',
              style: ArenaText.cardTitle(size: 14).copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Link "Ver plan semanal"
        GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Plan semanal: próximamente.'),
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 2),
              ),
            );
          },
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Ver plan semanal',
                  style: ArenaText.cardTitle(size: 13).copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 14,
                  color: ArenaTokens.ink,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── States auxiliares ───────────────────────────────────

class _CaloriasSkeleton extends StatelessWidget {
  const _CaloriasSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: const SizedBox(
        height: 110,
        child: Center(
          child: CircularProgressIndicator(color: ArenaTokens.primary),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArenaTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No pude cargar tu nutrición',
            style: ArenaText.cardTitle(size: 14, color: ArenaTokens.danger),
          ),
          const SizedBox(height: 6),
          Text(message, style: ArenaText.subtitle().copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}
