# 🤖 Módulo: IA local por WiFi

> **Estado:** ✅ Implementado · **Tipo:** configuración de red (cliente + dev backend).

## Propósito

Permitir que la app del teléfono use un **LLM que corre en la computadora** (LM Studio) en lugar de la nube (Gemini), comunicándose por la **red WiFi** que ambos comparten. Útil para desarrollar/demostrar sin gastar cuota de Gemini y con datos privados que no salen de la red local.

## Topología

Clave: la app **no** habla directo con el LLM. Habla con el **backend GraphQL corriendo en la compu**, que orquesta los prompts (principio *cliente = transporte*). Solo el LLM cambia de la nube a local.

```mermaid
graph LR
    subgraph Teléfono["📱 Teléfono (WiFi)"]
        APP["App Flutter<br/>GRAPHQL_URL → IP de la compu"]
    end
    subgraph Compu["💻 Computadora (WiFi · misma red)"]
        BE["Backend GraphQL<br/>Deno · 0.0.0.0:8000"]
        LM["LM Studio<br/>localhost:1234<br/>(modelo VL para visión)"]
    end
    CLOUD[("☁️ Supabase<br/>Auth + Postgres")]

    APP -->|"HTTP · :8000<br/>(cleartext LAN)"| BE
    BE -->|localhost:1234| LM
    BE -->|HTTPS| CLOUD
    APP -.->|HTTPS · auth| CLOUD
```

> El backend local sigue usando **Supabase cloud** para auth y base de datos (`SUPABASE_URL` apunta al proyecto remoto). Solo el LLM es local.

## Qué se configuró

Para que el teléfono alcance el backend en la compu por HTTP plano hubo que resolver 4 cosas:

| # | Pieza | Detalle |
|---|---|---|
| 1 | **Backend escucha en `0.0.0.0`** | `Deno.serve` ya lo hace por defecto → accesible desde la LAN sin tocar `index.ts` (compartido con producción). |
| 2 | **Cleartext HTTP en Android** | Android bloquea HTTP por defecto. Se agregó [`network_security_config.xml`](../../android/app/src/main/res/xml/network_security_config.xml): HTTPS por defecto, con **excepción cleartext** solo para la IP de la compu (+ `10.0.2.2`, `localhost`). Referenciado en el `AndroidManifest.xml` junto al permiso `INTERNET`. |
| 3 | **Cleartext HTTP en iOS** | Se agregó `NSAllowsLocalNetworking` en [`Info.plist`](../../ios/Runner/Info.plist): permite HTTP a la red local sin abrir el resto del tráfico. |
| 4 | **Apuntar el cliente** | `--dart-define=GRAPHQL_URL=http://<IP-de-la-compu>:8000/graphql` (override de [`env.dart`](../../lib/config/env.dart)). |

### Seguridad

La config de red **no debilita producción**: por defecto sigue siendo HTTPS-only. El cleartext se permite **solo** hacia la IP de desarrollo listada. Si la compu cambia de IP (otra red / DHCP), hay que actualizar esa IP y recompilar (o reservar IP fija en el router).

## Cómo usarlo (paso a paso)

```mermaid
graph TD
    A["1 · LM Studio en la compu<br/>cargar modelo + Start Server :1234"] --> B["2 · Backend local<br/>./scripts/dev-llm-backend.sh"]
    B --> C["3 · Aceptar firewall macOS<br/>(conexiones entrantes a deno)"]
    C --> D["4 · App en el teléfono<br/>flutter run --dart-define=GRAPHQL_URL=http://IP:8000/graphql"]
    D --> E["5 · Verificar<br/>navegador del teléfono → http://IP:8000/graphql (GraphiQL)"]
```

1. **LM Studio** (compu): cargá un modelo y arrancá el server (puerto `1234`).
   > ⚠️ Para el **análisis de comida por foto** el modelo debe tener **visión** (ej. `qwen2.5-vl-7b-instruct`). Un modelo solo-texto sirve para planes y coach, pero no ve fotos. Ajustá `LLM_MODEL` en `supabase/functions/.env.local`.
2. **Backend local** (compu): `./scripts/dev-llm-backend.sh` — levanta el Edge Function como proceso Deno en `0.0.0.0:8000`, leyendo `.env.local` (`LLM_BASE_URL=http://localhost:1234/v1`).
3. **Firewall macOS**: la primera vez, permití conexiones entrantes para `deno`.
4. **App** (teléfono, misma WiFi): `flutter run -d <device> --dart-define=GRAPHQL_URL=http://<IP>:8000/graphql`.
5. **Verificá**: abrí `http://<IP>:8000/graphql` en el navegador del teléfono — si aparece GraphiQL, la red está OK.

## Selección de proveedor de LLM

El backend elige el proveedor en `llm.ts` según variables de entorno, **sin tocar los resolvers**:

```mermaid
graph TD
    Q{"¿LLM_BASE_URL<br/>está seteada?"} -->|sí| A["OpenAI-compatible<br/>(LM Studio / Ollama / Groq)"]
    Q -->|no| B["Gemini 2.5 Flash<br/>(GEMINI_API_KEY)"]
```

| Variable | Para qué |
|---|---|
| `LLM_BASE_URL` | Endpoint OpenAI-compatible (ej. `http://localhost:1234/v1`). Si está, gana. |
| `LLM_MODEL` | Nombre del modelo cargado (ej. `qwen2.5-vl-7b-instruct`). |
| `GEMINI_API_KEY` | Fallback cloud si no hay `LLM_BASE_URL`. |

## Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| La app no conecta | Firewall de macOS bloquea `deno` | Permitir en Ajustes → Red → Firewall |
| No conecta desde otra red | La IP de la compu cambió | Actualizar la IP en `network_security_config.xml` y en `--dart-define`, recompilar |
| Conecta pero el análisis de foto falla | El modelo de LM Studio no tiene visión | Cargar un modelo VL (Qwen2.5-VL) |
| Nada llega al teléfono | WiFi con aislamiento de clientes (guest/pública) | Usar una red doméstica |
