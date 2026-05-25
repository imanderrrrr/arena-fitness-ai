// Traducción EN → ES rioplatense de recetas, en una sola llamada al LLM.
// El LLM recibe nombre + ingredientes + pasos en inglés y devuelve los
// mismos campos en español, preservando estructura.
//
// NO inventa datos nuevos (macros, prep_minutes, servings) — eso ya viene
// de Spoonacular y no necesita traducción.

import { callLLM } from "./llm.ts";
import type { IngredientLite } from "./spoonacular.ts";

export interface RecipeTranslation {
  name_es: string;
  ingredients_es: IngredientLite[];
  steps_es: string[];
}

const TRANSLATION_SCHEMA = {
  type: "object",
  properties: {
    name_es: { type: "string" },
    ingredients_es: {
      type: "array",
      items: {
        type: "object",
        properties: {
          name: { type: "string" },
          amount: { type: "number" },
          unit: { type: "string" },
          original: { type: "string" },
        },
        required: ["name", "amount", "unit", "original"],
      },
    },
    steps_es: {
      type: "array",
      items: { type: "string" },
    },
  },
  required: ["name_es", "ingredients_es", "steps_es"],
};

export async function translateRecipe(
  nameEn: string,
  ingredientsEn: IngredientLite[],
  stepsEn: string[],
): Promise<RecipeTranslation> {
  const prompt =
    `Sos un traductor de recetas al español rioplatense (Argentina). Traducí la siguiente receta del inglés. Reglas:

1. INGREDIENTES: NO inventes ni quites — la lista en español debe tener exactamente la misma cantidad de items que la inglesa, en el mismo orden.
2. NO cambies cantidades ni "amount". El "unit" sí lo traducís ("cup" → "taza", "tbsp" → "cda", "tsp" → "cdta", "oz" → "oz", "g" se queda en "g", "ml" se queda en "ml").
3. Vocabulario rioplatense: palta (no aguacate), choclo (no maíz), durazno (no melocotón), arvejas (no guisantes), manteca (no mantequilla), frutillas (no fresas).
4. Verbos en pasos: usá vos (cortá, mezclá, calentá, agregá, batí, dorá, salpimentá).
5. "name" del ingrediente: limpio y corto. "original": traducí la frase completa con cantidad.

6. ★ PASOS — REGLA CRÍTICA: cada paso debe contener UNA SOLA acción concreta (máximo 2 si son inseparables). Si un paso del inglés agrupa varias acciones encadenadas, DIVIDILO en pasos separados. La cantidad final de pasos en español puede (y debe) ser MAYOR que la cantidad original. Nunca menor.

   Ejemplo:
   Inglés (1 paso): "Add the quinoa to the pan, mix well. Slowly add the broth and bring to a boil. Cover, reduce heat to low and cook for 15 minutes. In the last 2-3 minutes, add the broccolini on top of the quinoa without stirring and cover. Uncover, mix the quinoa with the broccolini. Adjust salt and pepper."
   Español (6 pasos separados):
     "Agregá la quinoa al sartén y mezclá bien."
     "Agregá el caldo de a poco y llevá a ebullición."
     "Cubrí con la tapa, bajá el fuego al mínimo y cociná 15 minutos."
     "En los últimos 2-3 minutos, agregá el broccolini encima de la quinoa sin mezclar y tapá."
     "Destapá y mezclá la quinoa con el broccolini."
     "Ajustá sal y pimienta a gusto."

7. Pasos: claros, accionables, sin numerar (el cliente numera al renderizar). Máximo ~25 palabras por paso.
8. NADA de markdown ni comentarios fuera del JSON.

RECETA EN INGLÉS:
- Nombre: ${nameEn}
- Ingredientes (NO copies los campos amount/unit textualmente al "original"; el "original" es la frase humana en español):
${ingredientsEn.map((i, idx) => `  ${idx + 1}. "${i.original}"`).join("\n")}
- Pasos:
${stepsEn.map((s, idx) => `  ${idx + 1}. ${s}`).join("\n")}

★ FORMATO del "original" (CRÍTICO): NUNCA incluyas "name=", "amount=", "unit=" ni paréntesis con metadata. El "original" es exactamente cómo se diría la cantidad en una receta de cocina. Ejemplos VÁLIDOS:
  - "1/3 taza de castañas de cajú picadas"
  - "2 cdas de aceite de oliva"
  - "sal y pimienta a gusto"
Ejemplos INVÁLIDOS:
  - "1/3 cup raw cashews (name=\"cashews\", amount=0.33...)"  ← contaminado
  - "1 taza chopped onion"                                   ← inglés mezclado

Devolveme un JSON con name_es, ingredients_es (array del MISMO largo que el inglés, en el mismo orden — un objeto por cada ingrediente) y steps_es (array que PUEDE TENER MÁS PASOS que el original, nunca menos).`;

  const result = await callLLM({
    prompt,
    schema: TRANSLATION_SCHEMA,
    temperature: 0.3,
    taskName: "recipe_translation",
  });

  const out: RecipeTranslation = {
    name_es: String(result.name_es ?? ""),
    ingredients_es: (result.ingredients_es as IngredientLite[] ?? []).map(
      (i) => ({
        name: String(i.name ?? ""),
        amount: Number(i.amount ?? 0),
        unit: String(i.unit ?? ""),
        original: String(i.original ?? ""),
      }),
    ),
    steps_es: (result.steps_es as string[] ?? []).map((s) => String(s)),
  };

  // Sanidad: ingredientes deben coincidir exactamente (no inventamos ni
  // descartamos comida).
  if (out.ingredients_es.length !== ingredientsEn.length) {
    throw new Error(
      `Traducción inconsistente: ${out.ingredients_es.length} ingredientes traducidos vs ${ingredientsEn.length} originales`,
    );
  }
  // Pasos: el prompt PIDE dividir pasos largos, así que steps_es puede tener
  // más pasos que el original. Solo rechazamos si tiene MENOS (mergeó).
  if (out.steps_es.length < stepsEn.length) {
    throw new Error(
      `Traducción inconsistente: ${out.steps_es.length} pasos traducidos vs ${stepsEn.length} originales (no se permite mergear)`,
    );
  }
  // Tope superior razonable para detectar alucinación: no más de 4x.
  if (out.steps_es.length > stepsEn.length * 4 + 4) {
    throw new Error(
      `Traducción sospechosa: ${out.steps_es.length} pasos para ${stepsEn.length} originales (>4x)`,
    );
  }

  return out;
}

/**
 * Genera la versión "blob lowercase" de los ingredientes en español para
 * alimentar `ingredients_blob_es` (que después concatena el blob generated
 * `ingredient_blob` usado en match_recipe).
 */
export function ingredientsBlobEs(ingredients: IngredientLite[]): string {
  return ingredients
    .map((i) => `${i.name} ${i.original ?? ""}`.toLowerCase())
    .join(" | ");
}

// ─── Simplificación de query para Spoonacular ──────────────────────
//
// Las sugerencias del plan vienen como frases descriptivas en español
// ("Pollo a la plancha con arroz integral y ensalada variada"). Spoonacular
// es un API en inglés y rechaza queries largas. Necesitamos extraer 2-4
// keywords en inglés que sí matcheen.

const SEARCH_QUERY_SCHEMA = {
  type: "object",
  properties: {
    query: { type: "string" },
  },
  required: ["query"],
};

/**
 * Convierte una sugerencia descriptiva en español a 2-4 keywords en inglés
 * óptimos para Spoonacular. Devuelve el string raw para meter en `?query=...`.
 *
 * Si la conversión falla, devolvé el original (Spoonacular puede aún devolver
 * algo si es un nombre simple tipo "pasta carbonara").
 */
export async function extractSearchQuery(suggestion: string): Promise<string> {
  const prompt =
    `Convertí esta sugerencia de comida en español a 2-4 keywords en INGLÉS para buscar en una API de recetas. Priorizá: proteína principal + método de cocción + carbohidrato. Ignorá detalles entre paréntesis y conectores ("o", "con", "y").

EJEMPLOS:
- "Pollo a la plancha con arroz integral y ensalada" → "grilled chicken rice"
- "Avena con frutas y nueces" → "oatmeal fruit nuts"
- "Pasta con salsa de tomate y carne molida" → "pasta tomato meat sauce"
- "Sándwich de pollo con palta" → "chicken avocado sandwich"
- "Batido de proteína con banana y mantequilla de maní" → "protein banana peanut smoothie"
- "Lentejas con vegetales" → "lentil vegetable stew"
- "Galletas de arroz con palta y huevo cocido" → "rice cake avocado egg"

SUGERENCIA: "${suggestion}"

Devolveme JSON con un campo "query" conteniendo los keywords. SIN comillas extra, SIN explicación.`;

  try {
    const result = await callLLM({
      prompt,
      schema: SEARCH_QUERY_SCHEMA,
      temperature: 0.2,
      taskName: "search_query",
    });
    const q = String(result.query ?? "").trim();
    return q.length > 0 ? q : suggestion;
  } catch (_e) {
    return suggestion;
  }
}
