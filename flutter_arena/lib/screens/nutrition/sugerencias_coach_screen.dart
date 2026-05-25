import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/recipe_summary.dart';
import '../../data/plan/plan.dart';
import '../../providers/meal_providers.dart';
import '../../providers/plan_providers.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';
import '../../widgets/home_header.dart';

/// Lista recetas del catálogo agrupadas por comida del plan. Cada receta
/// abre el detalle generado por backend (no LLM). Reemplaza la lista
/// hardcoded original.
class SugerenciasCoachScreen extends ConsumerWidget {
  const SugerenciasCoachScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanWithTodayProvider);

    return DetailScaffold(
      title: 'Sugerencias del coach',
      subtitle: 'Recetas que encajan con tu plan',
      body: planAsync.when(
        loading: () => const _Loading(),
        error: (e, _) => _Error(message: e.toString()),
        data: (plan) {
          final meals = plan?.data?.nutrition.meals ?? const <PlanMeal>[];
          if (meals.isEmpty) return const _Empty();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CoachBand(
                icon: LucideIcons.sparkles,
                message:
                    'Tocá una receta para ver ingredientes, pasos y macros.',
              ),
              const SizedBox(height: 14),
              for (final m in meals) _MealGroup(meal: m),
            ],
          );
        },
      ),
    );
  }
}

class _MealGroup extends ConsumerWidget {
  final PlanMeal meal;
  const _MealGroup({required this.meal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(recipesForMealProvider(
      RecipesForMealArgs(
        mealName: meal.name,
        targetCalories: meal.calories,
        limit: 4,
      ),
    ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(meal.name, style: ArenaText.cardTitle(size: 14)),
              Text(
                '${meal.calories} kcal objetivo',
                style: ArenaText.subtitle().copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        recipesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: ArenaTokens.primary,
                ),
              ),
            ),
          ),
          error: (e, _) => _EmptyOrError(
            isError: true,
            message: 'No pude cargar opciones para ${meal.name.toLowerCase()}.',
            actionLabel: 'Reintentar',
            onAction: () => ref.invalidate(recipesForMealProvider(
              RecipesForMealArgs(
                mealName: meal.name,
                targetCalories: meal.calories,
                limit: 4,
              ),
            )),
          ),
          data: (recipes) {
            if (recipes.isEmpty) {
              return _EmptyOrError(
                isError: false,
                message:
                    'Todavía no hay recetas para ${meal.name.toLowerCase()} '
                    'cerca de ${meal.calories} kcal en tu catálogo.',
                actionLabel: null,
                onAction: null,
              );
            }
            return Column(
              children: [
                for (final r in recipes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RecipeRow(
                      recipe: r,
                      mealName: meal.name,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Card unificado para los dos estados de "no hay recetas":
///   - `isError: true` (red/auth/server): mensaje + botón Reintentar.
///   - `isError: false` (no hay match en el catálogo): mensaje cordial sin acción.
class _EmptyOrError extends StatelessWidget {
  final bool isError;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _EmptyOrError({
    required this.isError,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: ArenaTokens.surface,
        border: Border.all(color: ArenaTokens.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isError
                  ? const Color(0x1AD1402C)
                  : ArenaTokens.primaryTint,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              isError ? LucideIcons.alertCircle : LucideIcons.search,
              size: 18,
              color: isError ? ArenaTokens.danger : ArenaTokens.primaryPress,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: ArenaTokens.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ArenaTokens.border),
                ),
                child: Text(
                  actionLabel!,
                  style: ArenaText.cardTitle(size: 12).copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecipeRow extends StatelessWidget {
  final RecipeSummary recipe;
  final String mealName;
  const _RecipeRow({required this.recipe, required this.mealName});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final qs = Uri(queryParameters: {
          'recipeId': recipe.id,
          'mealName': mealName,
        }).query;
        context.push('/nutrition/detalle?$qs');
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          border: Border.all(color: ArenaTokens.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ArenaTokens.primaryTint,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.utensils,
                size: 22,
                color: ArenaTokens.primaryPress,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ArenaText.cardTitle(size: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${recipe.calories} kcal · ${recipe.proteinG} g P · ${recipe.prepMinutes} min',
                    style: ArenaText.subtitle().copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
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

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 240,
      child: Center(child: CircularProgressIndicator(color: ArenaTokens.primary)),
    );
  }
}

class _Error extends StatelessWidget {
  final String message;
  const _Error({required this.message});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No pude cargar tu plan',
            style: ArenaText.cardTitle(size: 14, color: ArenaTokens.danger),
          ),
          const SizedBox(height: 6),
          Text(message, style: ArenaText.subtitle().copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sin sugerencias todavía', style: ArenaText.cardTitle(size: 16)),
          const SizedBox(height: 6),
          Text(
            'Generá tu plan desde el onboarding para ver recetas personalizadas.',
            style: ArenaText.subtitle().copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
