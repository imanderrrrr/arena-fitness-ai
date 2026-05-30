# 🍽️ Módulo: Análisis de comida por foto

> **Estado:** ✅ Implementado · **Tipo:** feature nuevo (cliente + backend) · **Requiere:** LLM con visión (Gemini 2.5 Flash o un modelo VL en LM Studio).

## Propósito

El usuario saca una foto de su plato y la app estima **qué comida es** y sus **macros** (calorías, proteínas, carbohidratos, grasas), con un desglose por componente. Tras revisar y, si hace falta, corregir, la comida se registra en su diario nutricional del día.

Fiel al principio *cliente = transporte*: la app solo **transporta la foto**; toda la estimación la hace el backend con el LLM. **La imagen no se persiste** en ningún lado — es un análisis efímero.

## Flujo de usuario

```mermaid
graph LR
    A["Tab Nutrición<br/>'Registrar comida'"] --> B["Registrar<br/>📷 cámara / galería"]
    B --> C["Analizando…<br/>(Gemini Vision)"]
    C --> D{"¿Es comida?"}
    D -->|sí| E["Revisar<br/>plato + macros + componentes"]
    D -->|no| F["'No reconocí comida'<br/>→ reintentar / cargar a mano"]
    E -->|Confirmar| G["✓ Registrado<br/>(meal_logs)"]
    E -->|Editar a mano| H["Editar<br/>corregir nombre/macros"]
    H -->|Guardar| G
    G --> I["Nutrición actualizada<br/>(consumo del día)"]
```

### Capturas (app real, análisis con Gemini Vision)

| 1 · Registrar | 2 · Elegir foto | 3 · Analizando | 4 · Revisión | 5 · Registrado |
|---|---|---|---|---|
| ![Registrar](../capturas/22-registrar-comida.png) | ![Galería](../capturas/23-registrar-galeria.png) | ![Analizando](../capturas/24-analizando.png) | ![Revisión](../capturas/25-revision.png) | ![Registrado](../capturas/26-comida-registrada.png) |

> Ejemplo real capturado: una foto de un sándwich se analizó como **"Sándwich de pollo y vegetales"** (confianza Alta, 550 kcal · 40 g P · 45 g C · 25 g G), con desglose de componentes (pan tostado 220 kcal, pechuga de pollo 180 kcal), y se registró en el diario del día.

## Arquitectura del módulo

```mermaid
sequenceDiagram
    participant U as Usuario
    participant RS as RegistrarComidaScreen
    participant IP as image_picker
    participant AR as MealAnalysisRepository
    participant B as Edge Function
    participant G as Gemini Vision
    participant RV as RevisionComidaScreen
    participant LR as MealLog (logCustomMeal)
    participant DB as meal_logs

    U->>RS: toca "Sacar foto"
    RS->>IP: pickImage(camera/gallery, maxWidth 1280, q70)
    IP-->>RS: bytes (jpg comprimido)
    RS->>AR: analyze(base64)
    AR->>B: mutation analyzeMealPhoto(imageBase64)
    Note over B: requireUser · valida tamaño/mime
    B->>G: prompt nutricionista + imagen inline
    G-->>B: { dishName, macros, components, confidence }
    B-->>AR: MealAnalysis (saneado)
    AR-->>RS: MealAnalysis
    RS->>RV: push(extra: análisis + foto)
    U->>RV: "Confirmar"
    RV->>LR: logCustomMeal(name, macros, mealName)
    LR->>B: mutation logCustomMeal
    B->>DB: INSERT (recipe_id NULL)
    DB-->>B: meal_log
    B-->>RV: ok → invalida todayNutrition
```

## Backend

### Abstracción de visión (`llm.ts`)

`callLLM()` ganó soporte multimodal: un campo opcional `images: [{ mimeType, base64 }]`. Según el proveedor:
- **Gemini:** las imágenes se agregan como `inline_data` parts.
- **OpenAI-compatible (LM Studio):** se agregan como `image_url` con data-URI.

Esto mantiene intacta la abstracción de proveedor: el mismo resolver funciona con Gemini cloud o con un modelo de visión local.

### Resolvers (`resolvers.ts`)

| Operación | Tipo | Qué hace |
|---|---|---|
| `analyzeMealPhoto(imageBase64, mimeType)` | Mutation | Valida la imagen (no vacía, ≤ ~10 MB, MIME permitido), arma el prompt de nutricionista, llama al LLM con visión y **sanea** la respuesta. **No persiste nada.** |
| `logCustomMeal(clientDate, name, mealName, calories, proteinG, carbsG, fatsG)` | Mutation | Inserta una comida ad-hoc en `meal_logs` con `recipe_id = NULL`. Reutiliza la misma tabla que el registro desde catálogo. |

**Prompt** (resumen): *"Sos un nutricionista argentino. Identificá el plato, estimá la porción visible y los macros TOTALES de esa porción, desglosá hasta 6 componentes, y devolvé confianza alta/media/baja. Si no hay comida, `is_food=false`."* Temperatura 0.2 (precisión sobre creatividad).

**Schema forzado** (`MEAL_ANALYSIS_SCHEMA`): el LLM devuelve JSON validado con `is_food`, `dish_name`, `portion_description`, `confidence`, `calories`, `protein_g`, `carbs_g`, `fats_g`, `components[]`.

**Saneo de salida** (`mapMealAnalysis`): clamp de valores a ≥ 0, enum de confianza a `ALTA/MEDIA/BAJA`, componentes sin nombre descartados, y si `is_food=false` se fuerzan los macros a 0 (coherencia).

### Tipos GraphQL (`schema.ts`)

```graphql
enum MealAnalysisConfidence { ALTA MEDIA BAJA }

type MealComponent { name: String!  quantity: String!  calories: Int! }

type MealAnalysis {
  isFood: Boolean!
  dishName: String!
  portionDescription: String!
  confidence: MealAnalysisConfidence!
  calories: Int!  proteinG: Int!  carbsG: Int!  fatsG: Int!
  components: [MealComponent!]!
}
```

## Frontend

### Modelos y red (`lib/data/meal/`)

| Archivo | Rol |
|---|---|
| [`meal_analysis.dart`](../../lib/data/meal/meal_analysis.dart) | Modelos `MealAnalysis`, `MealComponent`, enum `MealConfidence`. |
| [`meal_analysis_repository.dart`](../../lib/data/meal/meal_analysis_repository.dart) | POST HTTP directo a `analyzeMealPhoto`, timeout 60 s (Gemini Vision tarda). |
| [`meal_log_repository.dart`](../../lib/data/meal/meal_log_repository.dart) | Método `logCustomMeal` (junto al `logMeal` de catálogo). |

### Estado (`lib/providers/`)

- [`meal_analysis_providers.dart`](../../lib/providers/meal_analysis_providers.dart) — provider del repositorio de análisis.
- [`meal_log_providers.dart`](../../lib/providers/meal_log_providers.dart) — `LogMealNotifier.logCustomMeal()`, que tras registrar **invalida** `todayNutritionProvider` y `recipesForRemainingProvider` para refrescar el tab.

### Pantallas (`lib/screens/nutrition/`)

| Pantalla | Rol |
|---|---|
| [`registrar_comida_screen.dart`](../../lib/screens/nutrition/registrar_comida_screen.dart) | Captura: bottom-sheet cámara/galería, comprime, llama al análisis, overlay "Analizando…", navega a revisión. |
| [`revision_comida_screen.dart`](../../lib/screens/nutrition/revision_comida_screen.dart) | Muestra la estimación **real** + preview de la foto + badge de confianza. Maneja el caso "no es comida". "Confirmar" registra; "Editar a mano" navega a editar. |
| [`editar_datos_comida_screen.dart`](../../lib/screens/nutrition/editar_datos_comida_screen.dart) | Prellena con la estimación, deja corregir nombre/macros y registra. También es la pantalla de **carga manual** (sin foto). |
| [`comida_registrada_modal.dart`](../../lib/screens/nutrition/comida_registrada_modal.dart) | Bottom-sheet de confirmación con el resumen nutricional. |

Los datos viajan entre pantallas con [`meal_flow_args.dart`](../../lib/screens/nutrition/meal_flow_args.dart) vía `context.push(..., extra: ...)` de go_router (incluye los bytes de la foto **solo** para el preview).

## Base de datos

**No requirió migración.** La tabla `meal_logs` ya tenía `recipe_id` como **nullable** justamente para comidas ad-hoc:

```sql
CREATE TABLE meal_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  local_date date NOT NULL,
  recipe_id text REFERENCES recipes_catalog(id) ON DELETE SET NULL,  -- NULL = ad-hoc
  recipe_name text NOT NULL,
  meal_name text,
  calories integer NOT NULL,
  protein_g integer NOT NULL, carbs_g integer NOT NULL, fats_g integer NOT NULL,
  logged_at timestamptz NOT NULL DEFAULT now()
);
-- RLS: el usuario solo lee/inserta/borra sus propias filas.
```

## Privacidad

La UI lo promete explícitamente: *"La foto no se guarda. Solo analizo macros."* El diseño lo respeta — la imagen viaja como base64 **inline** en la mutation, se procesa en memoria y **nunca se persiste** (ni en Storage ni en la base). No hubo necesidad de Supabase Storage.

## De dónde venía (antes de este trabajo)

El módulo existía solo como **UI con datos hardcodeados**: la pantalla de revisión mostraba siempre *"Pollo grillado con arroz y verduras, 520 kcal"* y el botón "Registrar comida" del tab mostraba un *"próximamente"*. Este trabajo eliminó todos esos mocks y conectó el flujo de punta a punta con el backend y la base de datos.
