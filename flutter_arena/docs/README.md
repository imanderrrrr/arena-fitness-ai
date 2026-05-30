# Arena — Documentación técnica

**Arena** es una app de fitness con coach de IA: arma planes de entrenamiento y nutrición personalizados, registra tus sesiones y comidas, y te acompaña con un coach conversacional. Este directorio documenta la arquitectura y cada módulo del producto.

> **Stack:** Flutter + Riverpod + go_router (móvil) · Supabase Edge Function con GraphQL único (Deno) · PostgreSQL con RLS · LLM Gemini 2.5 Flash o LM Studio (intercambiable).

---

## Índice

### Fundamentos
| Documento | Contenido |
|---|---|
| [01 · Arquitectura](01-arquitectura.md) | Visión general, stack, el principio "cliente = transporte", capas y diagramas. |
| [02 · Backend y base de datos](02-backend-y-datos.md) | El Edge Function GraphQL, abstracción de LLM, tablas, RLS y deploy. |
| [03 · Build, ejecución y deploy](03-build-y-deploy.md) | Correr la app, compilar el APK, desplegar el backend y elegir el LLM. |

### Módulos
| Módulo | Estado | Documento |
|---|---|---|
| 🍽️ **Análisis de comida por foto** | ✅ Implementado | [modulos/analisis-comida-foto.md](modulos/analisis-comida-foto.md) |
| 🤖 **IA local por WiFi** | ✅ Implementado | [modulos/ia-local-wifi.md](modulos/ia-local-wifi.md) |
| 🔐 Autenticación | ✅ Producción | [modulos/autenticacion.md](modulos/autenticacion.md) |
| 📋 Onboarding y Plan | ✅ Producción | [modulos/onboarding-y-plan.md](modulos/onboarding-y-plan.md) |
| 🏋️ Entrenamiento | ✅ Producción | [modulos/entrenamiento.md](modulos/entrenamiento.md) |
| 🥗 Nutrición | ✅ Producción | [modulos/nutricion.md](modulos/nutricion.md) |
| 💬 Coach IA | ✅ Producción | [modulos/coach-ia.md](modulos/coach-ia.md) |
| 🏆 Liga | 🚧 UI sin backend | [modulos/liga.md](modulos/liga.md) |
| 👤 Perfil | ✅ Producción | [modulos/perfil.md](modulos/perfil.md) |

### Recursos
- [capturas/](capturas/) — capturas de pantalla de la app real.

---

## Mapa rápido del repositorio

```
flutter_arena/
├── lib/                          # App Flutter
│   ├── config/env.dart           # Endpoints (Supabase, GraphQL override)
│   ├── routing/app_router.dart   # go_router: todas las rutas
│   ├── data/<dominio>/           # Modelos + repositorios (HTTP a GraphQL)
│   ├── providers/                # Estado Riverpod
│   ├── screens/                  # Pantallas (UI pura)
│   └── widgets/                  # Componentes reutilizables
├── supabase/
│   ├── functions/graphql/        # ⭐ Edge Function único (Deno)
│   │   ├── schema.ts             # SDL GraphQL
│   │   ├── resolvers.ts          # Toda la lógica de negocio
│   │   ├── llm.ts                # Abstracción de LLM (Gemini / LM Studio)
│   │   └── spoonacular.ts ...    # Integraciones
│   └── migrations/               # Esquema SQL + RLS
└── docs/                         # Esta documentación
```

## Convención de la documentación

Cada documento de módulo sigue la misma estructura: **propósito → pantallas → estado (providers) → datos (modelos/repos) → backend (GraphQL/resolvers) → base de datos → flujo de usuario**. Los diagramas usan [Mermaid](https://mermaid.js.org/) (se renderizan en GitHub y la mayoría de editores Markdown).
