# 🔐 Módulo: Autenticación

> **Estado:** ✅ Producción · **Tipo:** login con Google + sesión Supabase.

## Propósito

Autenticar al usuario con Google Sign-In y mantener la sesión (JWT de Supabase) que autoriza cada request al backend. La sesión persiste entre reinicios de la app.

<img src="../capturas/01-bienvenida.png" width="300" alt="Pantalla de bienvenida / login" />

## Pantalla

| Pantalla | Rol |
|---|---|
| `screens/welcome_screen.dart` | Bienvenida con "Continuar con Google". Dispara el login y maneja estados de carga/error. |

## Estado (`lib/providers/auth_providers.dart`, `session_providers.dart`)

| Provider | Expone |
|---|---|
| `authStateChangesProvider` | Stream de eventos de auth (signIn, signOut, tokenRefreshed). |
| `currentSessionProvider` | La sesión actual (o `null`). |
| `currentUserProvider` | El usuario actual (atajo). |
| `signInControllerProvider` | `signInWithGoogle()` con estado de carga/error. |

## Datos (`lib/data/auth/auth_repository.dart`)

```dart
signInWithGoogle()  // GoogleSignIn nativo → idToken → Supabase.signInWithIdToken
signOut()           // Supabase.signOut + GoogleSignIn.signOut
```

Errores tipados: `AuthCancelled`, `AuthMisconfigured`, `AuthNetworkFailure`, `AuthUnknownFailure`.

## Flujo

```mermaid
sequenceDiagram
    participant U as Usuario
    participant W as WelcomeScreen
    participant G as Google Sign-In
    participant SB as Supabase Auth
    participant R as Router

    U->>W: "Continuar con Google"
    W->>G: signIn() nativo
    G-->>W: idToken
    W->>SB: signInWithIdToken(google, idToken)
    SB-->>W: Session (JWT)
    Note over R: authStateChanges emite
    R->>R: redirect según perfil
    R-->>U: Onboarding o Home
```

## Integración con el router

`app_router.dart` usa un `refreshListenable` que escucha `authStateChanges` y `currentProfile`. La lógica de redirección:

```
sin sesión        → /welcome
sesión + sin perfil cargado → se queda (espera)
sesión + onboarding incompleto → /onboarding
sesión + onboarding completo   → /home
```

> ⚠️ Si el perfil no carga (error de red o `PROFILE_MISSING`), el router no puede decidir y la app **queda en /welcome** aunque el login haya sido exitoso. El síntoma "inicié sesión y no pasó nada" suele ser esto, no un fallo de login. Ver [Onboarding y Plan](onboarding-y-plan.md).

## Configuración

- **Google OAuth**: `iosClientId` y `googleServerClientId` en [`env.dart`](../../lib/config/env.dart). En iOS, el reversed client ID va en `Info.plist` (`CFBundleURLSchemes`).
- **Supabase**: `supabaseUrl` y `supabaseAnonKey` (publishable) en `env.dart`. Siempre apuntan al proyecto remoto (auth no se redirige a local).
