# 03 · Build, ejecución y deploy

Guía operativa: correr la app en dev, compilar el APK, desplegar el backend y elegir el proveedor de LLM.

## Requisitos

| Herramienta | Para qué |
|---|---|
| Flutter 3.41+ | Compilar y correr la app |
| Xcode + simulador iOS / emulador Android | Probar en dispositivo |
| Deno 2.x | Validar y correr el backend localmente |
| Supabase CLI | Desplegar el Edge Function |
| LM Studio (opcional) | LLM local para [IA local por WiFi](modulos/ia-local-wifi.md) |

## Correr la app (desarrollo)

```bash
cd flutter_arena
flutter pub get
flutter run -d <device-id>          # apunta al backend en la nube (default)
flutter devices                      # lista de dispositivos/simuladores
```

### Elegir a qué backend apunta

El endpoint GraphQL se controla con `--dart-define=GRAPHQL_URL` (override de [`env.dart`](../lib/config/env.dart)):

| Objetivo | Comando |
|---|---|
| Nube (Gemini) — default | `flutter run -d <device>` |
| Backend local, mismo equipo | `flutter run -d <device> --dart-define=GRAPHQL_URL=http://127.0.0.1:8000/graphql` |
| Backend local, teléfono físico (WiFi) | `flutter run -d <device> --dart-define=GRAPHQL_URL=http://<IP-de-la-compu>:8000/graphql` |

> El login (Supabase Auth) y la base de datos siempre apuntan al proyecto remoto; solo el GraphQL de negocio se puede redirigir. Ver [IA local por WiFi](modulos/ia-local-wifi.md).

## Compilar el APK (Android)

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk (universal, ~57 MB)
```

Variantes:

| Comando | Resultado |
|---|---|
| `flutter build apk --release` | APK universal (3 ABIs) |
| `flutter build apk --release --split-per-abi` | 3 APKs de ~20 MB c/u |
| `flutter build appbundle` | `.aab` para Play Store |
| `... --dart-define=GRAPHQL_URL=http://<IP>:8000/graphql` | APK horneado a un backend específico |

> **Firma:** hoy el release firma con la **debug key** (instalable para probar, no apto para Play Store). Para publicar hace falta un keystore propio + `key.properties` + config de firma en `android/app/build.gradle`.

**Permisos:** el `AndroidManifest.xml` declara `INTERNET` y referencia `network_security_config.xml` (cleartext solo para la LAN de desarrollo). En iOS, el `Info.plist` declara el uso de cámara/fotos (`image_picker`) y `NSAllowsLocalNetworking`.

## Desplegar el backend (Edge Function)

```bash
cd flutter_arena
supabase functions deploy graphql --project-ref <project-ref>
```

- `verify_jwt=true`: el gateway valida el JWT antes de la función.
- Cada deploy crea una versión nueva; rollback = volver a una versión anterior.
- **Secrets** (Edge Functions → Secrets): `GEMINI_API_KEY` (cloud) y/o `LLM_BASE_URL` (local), más `SUPABASE_SERVICE_ROLE_KEY`.

### Correr el backend localmente (con LM Studio)

```bash
./scripts/dev-llm-backend.sh   # Deno en 0.0.0.0:8000, lee supabase/functions/.env.local
```

## Verificaciones antes de publicar

| Check | Comando |
|---|---|
| Tipos del backend | `cd supabase/functions/graphql && deno check index.ts` |
| Análisis estático del cliente | `flutter analyze lib/` |
| Build de release (AOT, más estricto que analyze) | `flutter build apk --release` |
| Schema GraphQL compone | construir `createSchema({typeDefs, resolvers})` sin error |

## Selección de proveedor de LLM

```mermaid
graph TD
    Q{"¿LLM_BASE_URL<br/>en el entorno del backend?"} -->|sí| A["OpenAI-compatible<br/>(LM Studio / Ollama)"]
    Q -->|no| B["Gemini 2.5 Flash<br/>(GEMINI_API_KEY)"]
```

> Para el [análisis de comida por foto](modulos/analisis-comida-foto.md) el modelo debe tener **visión**: Gemini 2.5 Flash la tiene nativamente; en LM Studio hay que cargar un modelo VL (ej. Qwen2.5-VL).

## Notas de mantenimiento

- El trigger `on_auth_user_created` (crea el perfil al registrarse) **no está en las migraciones** — conviene agregarlo. Usuarios anteriores a él pueden quedar sin perfil; se corrigen con un backfill desde `auth.users`. Ver [02 · Backend y datos](02-backend-y-datos.md).
