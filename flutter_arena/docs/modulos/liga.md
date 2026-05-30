# 🏆 Módulo: Liga

> **Estado:** 🚧 **UI sin backend** (prototipo) · **Tipo:** social / competitivo.

## Propósito (previsto)

Competir con amigos por puntos, rachas y retos semanales. Invitar a una liga, unirse, ver el ranking. **Hoy es solo interfaz** — no hay tablas, ni resolvers, ni providers que lo respalden.

| Liga (ranking) | Invitar amigos |
|---|---|
| ![Liga](../capturas/40-liga.png) | ![Invitar](../capturas/41-invitar-liga.png) |

## Pantallas (`lib/screens/liga/`)

| Pantalla | Rol |
|---|---|
| `liga_empty_screen.dart` | Estado sin liga: hero + features + "Invitar amigos" / "Unirme". |
| `invitar_modal_screen.dart` | Bottom-sheet con código **hardcodeado** (`FIT-8K2L`) y QR placeholder. |
| `liga_join_success_screen.dart` | Celebración post-ingreso (datos mock). |
| `modal_confirmacion_screen.dart` | Confirmación genérica ("¿Salir de la liga?"). |

## Estado actual

| Aspecto | Estado |
|---|---|
| Providers Riverpod | ❌ ninguno |
| Repositorios / modelos | ❌ ninguno |
| Operaciones GraphQL | ❌ ninguna |
| Tablas de base de datos | ❌ ninguna |
| Datos | hardcodeados (código de liga, nombres de rivales) |

> El tab "Liga" en el Inicio muestra "Aún no tienes rivales" con un botón "Invitar amigos" que abre el modal con datos de ejemplo.

## Trabajo pendiente para hacerlo funcional

```mermaid
graph TD
    A["Tablas: leagues, league_members,<br/>league_scores, league_challenges"] --> B["Resolvers: myLeague, joinLeague,<br/>leaveLeague, leagueRanking"]
    B --> C["Repos + providers Flutter:<br/>LeagueRepository, myLeagueProvider"]
    C --> D["Conectar las 4 pantallas<br/>a datos reales"]
```

1. **Base de datos:** `leagues`, `league_members`, `league_scores`, `league_challenges` con RLS.
2. **Backend:** queries (`myLeague`, `leagueMembers`, `leagueRanking`) y mutations (`createLeague`, `joinLeague`, `leaveLeague`, `logLeagueScore`).
3. **Cliente:** `LeagueRepository`, providers, y reemplazar los datos mock de las 4 pantallas.
4. **Puntos:** definir cómo se otorgan (p. ej. derivados de `workout_sessions` completadas).
