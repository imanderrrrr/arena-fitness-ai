# 👤 Módulo: Perfil

> **Estado:** ✅ Producción (lectura) · **Tipo:** ver y editar los datos del usuario.

## Propósito

Mostrar la identidad del usuario y permitir editar, por categoría, los mismos datos que se recogieron en el onboarding. También expone "cerrar sesión".

<img src="../capturas/50-perfil.png" width="300" alt="Tab Perfil" />

## Pantallas

| Pantalla | Rol |
|---|---|
| `screens/main/perfil_tab.dart` | Tab Perfil: avatar + nombre, plan (free/premium), tip del coach, "Tus datos" (4 secciones), "App y cuenta" (cerrar sesión). |
| `screens/edit/editar_sobre_vos_screen.dart` | Sexo, edad, peso, altura, actividad. |
| `screens/edit/editar_cuidado_personal_screen.dart` | Lesiones y condiciones de salud. |
| `screens/edit/editar_alimentacion_screen.dart` | Notas y alergias. |
| `screens/edit/editar_entrenamiento_coach_screen.dart` | Nickname, objetivo, lugar, días/semana, tono. |

## Estado y datos

Las pantallas de edición trabajan sobre `onboardingDraftProvider` (el mismo borrador en memoria del onboarding) inicializado desde el perfil. El modelo es `Profile` (ver [Onboarding y Plan](onboarding-y-plan.md)).

## Backend

Reutiliza las mismas operaciones del onboarding:

| Operación | Qué hace |
|---|---|
| `me` | Trae el usuario + su perfil. |
| `updateOnboarding(input)` | PATCH del perfil (un solo mutation para todas las secciones). |

No hay mutation por sección: cada pantalla manda un `updateOnboarding` con los campos que cambió.

## Base de datos

Tabla `profiles` (la misma del onboarding). RLS: el usuario solo accede a su propia fila.

## Flujo

```mermaid
graph LR
    A["Perfil tab"] --> B["sección editable<br/>(Sobre vos / Cuidado / …)"]
    B --> C["editar campos<br/>(draft en memoria)"]
    C --> D["Guardar<br/>updateOnboarding"]
    D --> E["invalida currentProfile<br/>→ UI refrescada"]
```

## Notas

- **Cerrar sesión** llama a `signOut()` (ver [Autenticación](autenticacion.md)) y el router vuelve a `/welcome`.
- Algunas pantallas de edición tienen el botón "Guardar" pendiente de cablear al mutation (TODO observado durante la documentación); la lógica de backend ya existe.
