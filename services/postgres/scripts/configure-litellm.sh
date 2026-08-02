#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
litellm_secrets="${1:-$root/../litellm/runtime/secrets.env}"
password=$(sed -n 's/^POSTGRES_PASSWORD=//p' "$root/runtime/secrets.env" | head -n 1)

test -n "$password" || { echo "PostgreSQL password is missing; run ./scripts/init.sh" >&2; exit 1; }
test -f "$litellm_secrets" || { echo "Missing $litellm_secrets" >&2; exit 1; }

database_url="postgresql://litellm:${password}@postgres:5432/litellm"
temporary=$(mktemp "${litellm_secrets}.tmp.XXXXXX")
trap 'rm -f "$temporary"' EXIT HUP INT TERM

awk -v url="$database_url" '
  BEGIN { replaced = 0 }
  /^DATABASE_URL=/ { print "DATABASE_URL=" url; replaced = 1; next }
  { print }
  END { if (!replaced) print "DATABASE_URL=" url }
' "$litellm_secrets" > "$temporary"

chmod 600 "$temporary"
mv "$temporary" "$litellm_secrets"
trap - EXIT HUP INT TERM

echo "LiteLLM DATABASE_URL now uses postgres:5432 on litellm-platform."
