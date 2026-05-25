import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/meal/recipe_summary.dart';
import '../../providers/meal_providers.dart';
import '../../theme.dart';
import '../../widgets/detail_scaffold.dart';

/// Lista de recetas favoritas del usuario (las que tocó "Guardar receta"
/// en el detalle).
class RecetasGuardadasScreen extends ConsumerWidget {
  const RecetasGuardadasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(mySavedRecipesProvider);

    return DetailScaffold(
      title: 'Mis recetas',
      subtitle: savedAsync.maybeWhen(
        data: (recipes) => '${recipes.length} guardadas',
        orElse: () => null,
      ),
      body: savedAsync.when(
        loading: () => const _Loading(),
        error: (e, _) => _ErrorBody(message: e.toString()),
        data: (recipes) {
          if (recipes.isEmpty) {
            return const _Empty();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in recipes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SavedRow(recipe: r),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  final RecipeSummary recipe;
  const _SavedRow({required this.recipe});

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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArenaTokens.surface,
          border: Border.all(color: ArenaTokens.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: ArenaTokens.primaryTint,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.bookmark,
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
                    maxLines: 2,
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

class _ErrorBody extends StatelessWidget {
  final String message;
  const _ErrorBody({required this.message});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No pude cargar tus favoritos',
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
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: ArenaTokens.inset,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              LucideIcons.bookmark,
              size: 28,
              color: ArenaTokens.textSec,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Todavía no guardaste recetas',
            style: ArenaText.cardTitle(size: 16),
          ),
          const SizedBox(height: 6),
          Text(
            'Tocá "Guardar receta" en cualquier detalle para tenerla acá.',
            textAlign: TextAlign.center,
            style: ArenaText.subtitle().copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
