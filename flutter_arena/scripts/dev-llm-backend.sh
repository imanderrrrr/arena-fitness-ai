#!/usr/bin/env bash
# Arranca el edge function GraphQL como un proceso Deno local, leyendo
# las env vars de supabase/functions/.env.local (LM Studio + Supabase remoto).
#
# Mucho más liviano que `supabase functions serve` porque no requiere arrancar
# todo el stack local (Docker + Postgres + Studio + etc).
#
# El server queda en http://127.0.0.1:8000 — desde Flutter en el simulator,
# usá:
#
#   flutter run -d <device> --dart-define=SUPABASE_URL=http://127.0.0.1:8000

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT/supabase/functions/.env.local"
ENTRYPOINT="$ROOT/supabase/functions/graphql/index.ts"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "❌ No existe $ENV_FILE — crealo (mirá .env.example) antes de correr." >&2
  exit 1
fi

if ! command -v deno >/dev/null 2>&1; then
  echo "❌ Falta deno. Instalalo con: brew install deno" >&2
  exit 1
fi

echo "🚀 Arrancando edge function local en http://127.0.0.1:8000"
echo "   Env file: $ENV_FILE"
echo "   Entry:    $ENTRYPOINT"
echo "   Ctrl+C para cortar."
echo

exec deno run \
  --allow-net \
  --allow-env \
  --env-file="$ENV_FILE" \
  "$ENTRYPOINT"
