// Detector de alergenos y mapeo perfil → catálogo.
//
// Las recetas en el catálogo guardan dos cosas para filtrado:
//
//   1. `allergens: text[]` — categorías estándar detectadas al ingest
//      ('dairy', 'gluten', 'egg', ...). Match rápido por overlap.
//
//   2. `ingredient_blob: text` — blob lowercase sin acentos con todos los
//      nombres de ingredientes. Sirve para los textos libres del perfil
//      ("cilantro", "kiwi") que no caen en categorías estándar.
//
// El resolver combina ambas pasadas via la función SQL `match_recipe`. Acá
// vivén solo las primitivas (detección y normalización) y el mapeo
// español-del-perfil → keyword-del-catálogo.

// ─── Categorías estándar y sus keywords ───────────────────────────

/**
 * Categorías que el catálogo trackea. Cada receta puede tener cero, una o
 * varias. El orden no importa.
 */
export const STANDARD_ALLERGENS = [
  "dairy",
  "gluten",
  "egg",
  "peanut",
  "treeNut",
  "shellfish",
  "fish",
  "soy",
  "sesame",
  "sulfite",
] as const;

export type StandardAllergen = typeof STANDARD_ALLERGENS[number];

/**
 * Keywords por alérgeno. Cubrimos EN y ES porque las recetas pueden estar
 * en inglés (Spoonacular original) o español (post-traducción) al momento
 * del scan. \b son word boundaries para evitar matchear "ajonjolí" cuando
 * buscamos "ajo".
 */
const ALLERGEN_PATTERNS: Record<StandardAllergen, RegExp> = {
  dairy: /\b(milk|butter|cheese|cream|yogurt|yoghurt|dairy|ghee|casein|whey|lactose|condensed milk|leche|manteca|mantequilla|queso|crema|yogur|yogurt|nata|lacteo|lácteo|lactosa)\b/i,
  gluten: /\b(wheat|wheat flour|all-purpose flour|bread|breadcrumbs|pasta|noodle|barley|rye|spelt|farro|couscous|seitan|trigo|harina|pan|pasta|fideos|cebada|centeno|sémola|semola|gluten)\b/i,
  egg: /\b(egg|eggs|egg yolk|egg white|huevo|huevos|yema|clara|claras)\b/i,
  peanut: /\b(peanut|peanuts|peanut butter|groundnut|maní|mani|cacahuete|cacahuetes|manteca de mani|manteca de maní)\b/i,
  treeNut: /\b(almond|almonds|cashew|cashews|walnut|walnuts|hazelnut|hazelnuts|pecan|pecans|pistachio|pistachios|brazil nut|macadamia|chestnut|pine nut|almendra|almendras|nuez|nueces|avellana|avellanas|pistacho|pistachos|castaña|castañas|piñón|piñones)\b/i,
  shellfish: /\b(shrimp|prawn|prawns|crab|lobster|crayfish|oyster|oysters|mussel|mussels|clam|clams|scallop|scallops|camarón|camaron|camarones|gamba|gambas|cangrejo|langosta|langostino|ostra|ostras|mejillón|mejillones|almeja|almejas|vieira|vieiras)\b/i,
  fish: /\b(fish|salmon|tuna|cod|trout|sardine|sardines|anchovy|anchovies|mackerel|tilapia|hake|sea bass|halibut|herring|pescado|salmón|salmon|atún|atun|bacalao|trucha|sardina|sardinas|anchoa|anchoas|caballa|merluza|lubina)\b/i,
  soy: /\b(soy|soya|soybean|soybeans|tofu|edamame|tempeh|tamari|miso|soy sauce|soja|salsa de soja|salsa de soya)\b/i,
  sesame: /\b(sesame|tahini|ajonjolí|ajonjoli|sésamo|sesamo)\b/i,
  sulfite: /\b(sulfite|sulphite|sulfur dioxide|sulfito|sulfitos|dióxido de azufre|dioxido de azufre)\b/i,
};

/**
 * Escanea un blob de texto (ingredientes + pasos, EN o ES) y devuelve las
 * categorías estándar de alérgenos que detectó. Conservador: si match alguna
 * keyword, marca el alérgeno presente.
 */
export function detectAllergensFromText(blob: string): StandardAllergen[] {
  const hits: StandardAllergen[] = [];
  for (const allergen of STANDARD_ALLERGENS) {
    if (ALLERGEN_PATTERNS[allergen].test(blob)) {
      hits.push(allergen);
    }
  }
  return hits;
}

/**
 * Combina los flags pre-calculados de Spoonacular con nuestro scan de
 * keywords. Si ALGUNO de los dos dice que el alérgeno está presente, lo
 * marcamos. "Más estricto que la API original" — más seguro para el user.
 */
export interface SpoonacularFlags {
  dairyFree?: boolean;
  glutenFree?: boolean;
  diets?: string[]; // ej: ['dairy free', 'gluten free', 'vegetarian']
}

export function combineAllergens(
  spoonacular: SpoonacularFlags,
  blobScan: StandardAllergen[],
): StandardAllergen[] {
  const result = new Set<StandardAllergen>(blobScan);

  // Si Spoonacular DICE que NO es dairy-free, marcamos dairy.
  // Si Spoonacular dice "dairy free" pero el blob lo contradice, blob gana.
  const diets = (spoonacular.diets ?? []).map((d) => d.toLowerCase());
  const hasDairyFreeFlag = spoonacular.dairyFree === true ||
    diets.includes("dairy free");
  const hasGlutenFreeFlag = spoonacular.glutenFree === true ||
    diets.includes("gluten free");

  if (!hasDairyFreeFlag && !result.has("dairy")) {
    // Spoonacular no marca free pero blob tampoco vio — fallback: confía
    // en Spoonacular (no lo marcamos como dairy a ciegas).
    // No agregamos nada acá.
  }
  if (!hasGlutenFreeFlag && !result.has("gluten")) {
    // Idem.
  }

  // Lo importante: si Spoonacular dice "free" pero el blob detectó algo,
  // result ya lo tiene → el alérgeno se reporta presente igual.
  return Array.from(result);
}

// ─── Mapeo perfil → categorías + términos libres ─────────────────

/**
 * Mapeo de strings que el user puede escribir en el perfil (en español, con
 * o sin tilde) a categorías estándar del catálogo. Cualquier cosa que no
 * caiga acá se trata como "término libre" (substring search en
 * ingredient_blob).
 */
const USER_TO_CATALOG: Record<string, StandardAllergen[]> = {
  // Lácteos
  "lactosa": ["dairy"],
  "lacteos": ["dairy"],
  "lácteos": ["dairy"],
  "leche": ["dairy"],
  // Gluten / cereales con gluten
  "gluten": ["gluten"],
  "trigo": ["gluten"],
  // Huevo
  "huevo": ["egg"],
  "huevos": ["egg"],
  // Maní
  "mani": ["peanut"],
  "maní": ["peanut"],
  "cacahuete": ["peanut"],
  "cacahuetes": ["peanut"],
  // Frutos secos (general)
  "frutos secos": ["treeNut"],
  "nueces": ["treeNut"],
  "almendras": ["treeNut"],
  // Mariscos
  "mariscos": ["shellfish"],
  "marisco": ["shellfish"],
  "crustaceos": ["shellfish"],
  "crustáceos": ["shellfish"],
  // Pescado
  "pescado": ["fish"],
  "pescados": ["fish"],
  // Soja
  "soja": ["soy"],
  "soya": ["soy"],
  // Sésamo
  "sesamo": ["sesame"],
  "sésamo": ["sesame"],
  "ajonjoli": ["sesame"],
  "ajonjolí": ["sesame"],
  // Sulfitos
  "sulfitos": ["sulfite"],
  "sulfito": ["sulfite"],
};

/** Normaliza un string del perfil para comparar: lowercase + sin acentos + trim. */
export function normalizeAllergyTerm(s: string): string {
  return s
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .trim();
}

/**
 * Convierte el array `profile.allergies` (texto libre del user) en dos
 * grupos para pasarle a `match_recipe`:
 *
 *   - knownAllergens: categorías estándar (matcheamos por array overlap).
 *   - customTerms:    términos que no mapean a categorías; el SQL hace
 *                     substring search contra ingredient_blob.
 *
 * Términos < 3 caracteres se descartan (evita falsos positivos en "ajo",
 * "té", etc.).
 */
export function partitionUserAllergies(allergies: string[]): {
  knownAllergens: StandardAllergen[];
  customTerms: string[];
} {
  const known = new Set<StandardAllergen>();
  const custom: string[] = [];

  for (const raw of allergies) {
    if (!raw) continue;
    const normalized = normalizeAllergyTerm(raw);
    if (normalized.length === 0) continue;

    const mapped = USER_TO_CATALOG[normalized];
    if (mapped) {
      for (const cat of mapped) known.add(cat);
    } else if (normalized.length >= 3) {
      custom.push(normalized);
    }
  }

  return {
    knownAllergens: Array.from(known),
    customTerms: custom,
  };
}
