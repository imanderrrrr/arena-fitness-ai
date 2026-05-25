// Cliente HTTP de Spoonacular (Recipe & Food API).
//
// Solo usamos dos endpoints:
//
//   - complexSearch: busca recetas por nombre/dieta, devuelve IDs.
//     Costo: 1 punto + 0.01 por receta retornada.
//
//   - GET /recipes/{id}/information: devuelve la receta completa con
//     ingredientes, pasos, macros, flags de dieta.
//     Costo: 1 punto.
//
// Free tier: 150 puntos/día. El cliente expone `getPointsUsedToday()` solo
// como info — Spoonacular trackea esto del lado servidor y devuelve 402
// si nos pasamos.

const BASE_URL = "https://api.spoonacular.com";

function apiKey(): string {
  const k = Deno.env.get("SPOONACULAR_API_KEY");
  if (!k) {
    throw new Error("SPOONACULAR_API_KEY no configurada");
  }
  return k;
}

// ─── Tipos del API (subset que nos interesa) ───────────────────────

/** Resultado de complexSearch: lista chica con IDs para después detallar. */
export interface SearchHit {
  id: number;
  title: string;
  image: string | null;
  imageType: string | null;
}

/** Detalle completo de una receta. */
export interface RecipeDetail {
  id: number;
  title: string;
  image: string | null;
  sourceUrl: string | null;
  servings: number;
  readyInMinutes: number | null;
  // Flags pre-calculados de Spoonacular (no 100% confiables — combinar con
  // nuestro scan de keywords).
  vegetarian: boolean;
  vegan: boolean;
  glutenFree: boolean;
  dairyFree: boolean;
  // Texturas / categorías.
  dishTypes: string[];
  cuisines: string[];
  diets: string[];
  // Ingredientes estructurados.
  extendedIngredients: SpoonacularIngredient[];
  // Pasos en formato analizado o como string libre.
  analyzedInstructions: AnalyzedInstructions[];
  instructions: string | null;
  // Nutrición. Solo viene si pedimos includeNutrition=true.
  nutrition?: {
    nutrients?: SpoonacularNutrient[];
  };
}

export interface SpoonacularIngredient {
  id: number | null;
  name: string;
  original: string; // "1 cup chopped onion"
  amount: number;
  unit: string;
  measures?: {
    metric?: { amount: number; unitShort: string };
  };
}

interface AnalyzedInstructions {
  name: string;
  steps: { number: number; step: string }[];
}

interface SpoonacularNutrient {
  name: string;
  amount: number;
  unit: string;
}

// ─── Búsquedas ─────────────────────────────────────────────────────

export interface SearchOptions {
  query?: string;
  number?: number; // 1-100
  type?: string; // 'breakfast', 'lunch', 'dinner', 'snack', 'dessert', ...
  diet?: string; // 'vegetarian', 'vegan', 'gluten free', ...
  intolerances?: string; // 'dairy,gluten,...' comma-separated
  minProtein?: number;
  maxCalories?: number;
  // Si true, complexSearch incluye nutrition + analyzed instructions y
  // evita una llamada extra a /information por receta. Costo: alto.
  // Por default lo dejamos en false (preferimos detail call individual).
  addRecipeInformation?: boolean;
  addRecipeNutrition?: boolean;
}

export async function searchRecipes(
  opts: SearchOptions,
): Promise<SearchHit[]> {
  const params = new URLSearchParams({
    apiKey: apiKey(),
    number: String(opts.number ?? 20),
  });
  if (opts.query) params.set("query", opts.query);
  if (opts.type) params.set("type", opts.type);
  if (opts.diet) params.set("diet", opts.diet);
  if (opts.intolerances) params.set("intolerances", opts.intolerances);
  if (opts.minProtein != null) params.set("minProtein", String(opts.minProtein));
  if (opts.maxCalories != null) params.set("maxCalories", String(opts.maxCalories));
  if (opts.addRecipeInformation) {
    params.set("addRecipeInformation", "true");
  }
  if (opts.addRecipeNutrition) {
    params.set("addRecipeNutrition", "true");
  }

  const url = `${BASE_URL}/recipes/complexSearch?${params}`;
  const res = await fetch(url);
  captureQuota(res);
  if (!res.ok) {
    const body = await res.text();
    throw new Error(
      `Spoonacular search ${res.status}: ${body.slice(0, 300)}`,
    );
  }
  const json = await res.json();
  return (json.results ?? []) as SearchHit[];
}

// ─── Detalle por ID ────────────────────────────────────────────────

/**
 * Punto-tracking real basado en los headers que Spoonacular devuelve en cada
 * response (X-API-Quota-Used / X-API-Quota-Left). Más fiable que estimar.
 * Se actualiza después de cada llamada exitosa.
 */
export let lastKnownQuota: { used: number; left: number } | null = null;

function captureQuota(res: Response) {
  const used = parseFloat(res.headers.get("x-api-quota-used") ?? "");
  const left = parseFloat(res.headers.get("x-api-quota-left") ?? "");
  if (!isNaN(used) && !isNaN(left)) {
    lastKnownQuota = { used, left };
  }
}

export async function fetchRecipeDetail(
  id: number | string,
): Promise<RecipeDetail> {
  const params = new URLSearchParams({
    apiKey: apiKey(),
    includeNutrition: "true",
  });
  const url = `${BASE_URL}/recipes/${id}/information?${params}`;
  const res = await fetch(url);
  captureQuota(res);
  if (!res.ok) {
    const body = await res.text();
    throw new Error(
      `Spoonacular detail(${id}) ${res.status}: ${body.slice(0, 300)}`,
    );
  }
  return await res.json() as RecipeDetail;
}

// ─── Helpers de extracción ─────────────────────────────────────────

/** Saca los pasos de la receta de la mejor fuente disponible. */
export function extractSteps(detail: RecipeDetail): string[] {
  // Preferimos analyzedInstructions (ya parseado y ordenado).
  const analyzed = detail.analyzedInstructions?.[0]?.steps ?? [];
  if (analyzed.length > 0) {
    return analyzed.map((s) => s.step.trim()).filter((s) => s.length > 0);
  }
  // Fallback: instructions string libre (HTML quitado).
  if (detail.instructions) {
    return detail.instructions
      .replace(/<[^>]+>/g, " ")
      .split(/(?:\.\s+|\.\s*$)/)
      .map((s) => s.trim())
      .filter((s) => s.length > 5);
  }
  return [];
}

/** Macros normalizadas a enteros por porción. */
export interface MacrosPerServing {
  calories: number;
  proteinG: number;
  carbsG: number;
  fatsG: number;
  fiberG: number | null;
}

export function extractMacros(detail: RecipeDetail): MacrosPerServing {
  const nutrients = detail.nutrition?.nutrients ?? [];
  const get = (name: string): number | null => {
    const n = nutrients.find((x) =>
      x.name.toLowerCase() === name.toLowerCase()
    );
    return n ? Math.round(n.amount) : null;
  };
  return {
    calories: get("Calories") ?? 0,
    proteinG: get("Protein") ?? 0,
    carbsG: get("Carbohydrates") ?? 0,
    fatsG: get("Fat") ?? 0,
    fiberG: get("Fiber"),
  };
}

/**
 * Concatena nombre + amount + unit + original de cada ingrediente en una
 * sola línea, lowercase. Se usa para alimentar `ingredients_blob_en` que
 * a su vez alimenta el `ingredient_blob` generated de la tabla.
 */
export function ingredientsBlob(detail: RecipeDetail): string {
  return detail.extendedIngredients
    .map((i) => `${i.name} ${i.original ?? ""}`.toLowerCase())
    .join(" | ");
}

/** Versión liviana de los ingredientes para guardar en jsonb. */
export interface IngredientLite {
  name: string;
  amount: number;
  unit: string;
  original: string;
}

export function extractIngredients(detail: RecipeDetail): IngredientLite[] {
  return detail.extendedIngredients.map((i) => ({
    name: i.name,
    amount: i.measures?.metric?.amount ?? i.amount,
    unit: i.measures?.metric?.unitShort ?? i.unit ?? "",
    original: i.original ?? "",
  }));
}
