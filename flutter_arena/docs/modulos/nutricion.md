# 🥗 Módulo: Nutrición

> **Estado:** ✅ Producción · **Tipo:** seguimiento nutricional diario + recetas.

## Propósito

Mostrar el estado nutricional del día (consumido vs objetivo), sugerir recetas del catálogo según el plan, y registrar comidas. Incluye el [análisis de comida por foto](analisis-comida-foto.md) (documentado aparte) y la carga manual. Todo el cálculo (sumas, restantes, filtrado por alergias) vive en el backend.

| Tab Nutrición (sugerencias) | Para terminar el día |
|---|---|
| ![Nutrición](../capturas/20-nutricion-sugerencias.png) | ![Terminar](../capturas/21-nutricion-terminar-dia.png) |

## Pantallas

| Pantalla | Rol |
|---|---|
| `screens/main/nutricion_tab.dart` | Tab principal: calorías de hoy, macros, recomendación del coach, sugerencias por comida, "para terminar el día", acciones. |
| `screens/nutrition/sugerencias_coach_screen.dart` | Recetas del plan agrupadas por comida. |
| `screens/nutrition/buscar_alimento_screen.dart` | Búsqueda de alimentos (UI; sin resolver de búsqueda por texto aún). |
| `screens/nutrition/recetas_guardadas_screen.dart` | Favoritos del usuario. |
| `screens/nutrition/meal_detail_screen.dart` | Detalle de una receta: ingredientes, pasos, macros, tip personalizado. |
| `screens/nutrition/registrar_comida_screen.dart` y flujo | Registro por foto / manual (ver [análisis de comida por foto](analisis-comida-foto.md)). |

## Estado (`lib/providers/`)

| Provider | Expone |
|---|---|
| `todayNutritionProvider` | Estado del día: consumido/objetivo/restante + logs. |
| `recipesForMealProvider({mealName, targetCalories})` | Recetas del catálogo para una comida, filtradas por alergias. |
| `recipesForRemainingProvider` | Recetas para cerrar el día según lo que falta. |
| `mealRecipeByIdProvider(id)` | Detalle de receta + tip del coach (LLM). |
| `mySavedRecipesProvider` / `saveRecipeNotifierProvider` | Favoritos. |
| `logMealNotifierProvider` | Registrar (`logMeal` / `logCustomMeal`) y borrar; invalida `todayNutrition`. |

## Datos (`lib/data/meal/`)

```
DayNutrition  { date, caloriesConsumed/Target/Remaining, protein…, carbs…, fats…, logs[] }
MealLog       { id, recipeId?, recipeName, mealName?, calories, proteinG, carbsG, fatsG, loggedAt }
MealRecipe    { id, title, calories, macros, ingredients[], steps[], coachTip, imageUrl, isSaved }
RecipeSummary { id, title, calories, macros, prepMinutes, imageUrl }
```

## Backend (resolvers)

| Operación | Qué hace |
|---|---|
| `todayNutrition(clientDate)` | Lee targets del plan + suma `meal_logs` de hoy → consumido/restante. |
| `recipesForMeal(mealName, targetCalories)` | Filtra `recipes_catalog` por dish_type + rango de kcal + alergias del perfil. |
| `recipesForRemaining(clientDate)` | Recetas que cubren las macros faltantes del día. |
| `mealRecipeById(id)` | Lookup en catálogo + genera `coach_tip` con LLM (cacheado por user). |
| `logMeal(clientDate, recipeId, mealName)` | Registra desde catálogo (snapshot). |
| `logCustomMeal(...)` | Registra ad-hoc (foto/manual), `recipe_id` NULL. |
| `saveRecipe` / `unsaveRecipe` | Favoritos (idempotente). |

## Base de datos

| Tabla | Contenido |
|---|---|
| `meal_logs` | Comidas registradas (snapshot de macros). |
| `recipes_catalog` | Catálogo curado (Spoonacular) con macros, dish_types, alérgenos. Búsqueda trigram + filtro de alergias vía `match_recipe()`. |
| `saved_recipes` | Favoritos (M:N user↔receta). |

## Flujo: registrar y ver el día

```mermaid
graph LR
    A["Sugerencia/receta"] -->|"logMeal"| M[("meal_logs")]
    B["Foto / manual"] -->|"logCustomMeal"| M
    M --> C["todayNutrition<br/>suma vs objetivo"]
    C --> D["Tab Nutrición<br/>calorías + macros + 'para terminar el día'"]
```

## Notas

- **Filtrado por alergias**: el perfil define alérgenos estándar (lácteos, gluten…) y términos libres; el backend excluye recetas incompatibles.
- **"Buscar alimento"** quedó como UI: no existe aún un resolver de búsqueda por texto libre en el catálogo (sí `recipesForMeal` por comida+kcal). Es trabajo pendiente.
- **Snapshots**: al registrar, los macros quedan fijos aunque la receta del catálogo cambie luego.
