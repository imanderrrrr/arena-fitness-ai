# 💬 Módulo: Coach IA

> **Estado:** ✅ Producción · **Tipo:** chat con IA + acciones aplicables al entreno.

## Propósito

Un asistente conversacional que aconseja sobre el entrenamiento y puede **proponer ajustes** al plan del día (reducir volumen, descanso extra, cambiar ejercicio). El usuario aplica la acción con un toque y queda registrada para la sesión de hoy. También genera el **tip diario** contextualizado.

<img src="../capturas/30-coach-chat.png" width="300" alt="Chat con la Coach IA" />

## Pantallas

| Pantalla | Rol |
|---|---|
| `screens/coach/coach_chat_screen.dart` | Chat: historial de mensajes, composer, y tarjetas de acción "Aplicar a hoy". Se abre desde el banner del Inicio. |

## Estado (`lib/providers/`)

| Provider | Expone |
|---|---|
| `coachMessagesProvider` | Historial de mensajes (máx 200). |
| `coachChatNotifierProvider` | `send(content)`, `applyAction(messageId)`, `clear()`. |
| `dailyCoachTipProvider` | Tip diario cacheado por (user, día). |

## Datos (`lib/data/coach/`)

```
CoachMessage { id, role ('user'|'assistant'), content, createdAt, action? }
CoachAction  { type, summary, details?, isApplied }
             // type: adjust_workout | reduce_volume | extra_rest | swap_exercise
```

## Backend (resolvers)

| Operación | Qué hace |
|---|---|
| `myCoachMessages(limit)` | Historial del chat. |
| `sendCoachMessage(clientDate, content)` | Persiste el mensaje del usuario, arma contexto (perfil + plan + workout de hoy + historial), llama al LLM con schema `{reply, action?}`, persiste la respuesta. |
| `applyCoachAction(messageId, clientDate)` | UPSERT en `workout_adjustments` por `(user, día)` — idempotente. |
| `clearCoachChat` | Borra el historial del usuario. |
| `dailyCoachTip(clientDate)` | Caché o genera el tip del día con el LLM según lo que toca hoy. |

## Base de datos

| Tabla | Contenido |
|---|---|
| `coach_chat_messages` | Mensajes (con `action_json` en los del assistant). |
| `workout_adjustments` | Ajuste aplicado al entreno de hoy (PK `user_id, local_date`). |
| `daily_coach_tips` | Tip diario cacheado (PK `user_id, local_date`). |

## Flujo

```mermaid
sequenceDiagram
    participant U as Usuario
    participant C as CoachChatScreen
    participant B as Edge Function
    participant L as LLM
    participant DB as coach_chat_messages

    U->>C: escribe un mensaje
    C->>B: sendCoachMessage(clientDate, content)
    B->>DB: INSERT mensaje del usuario
    B->>B: arma contexto (perfil + plan + historial)
    B->>L: prompt → { reply, action? }
    B->>DB: INSERT respuesta del assistant
    B-->>C: CoachMessage (con action si la hay)
    U->>C: "Aplicar a hoy" (si hay action)
    C->>B: applyCoachAction(messageId, clientDate)
    B->>B: UPSERT workout_adjustments
    B-->>C: ✓ aplicado
```
