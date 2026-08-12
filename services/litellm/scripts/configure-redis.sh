#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
redis_secret_file="$root/../redis/runtime/secrets.env"
litellm_secret_file="$root/runtime/secrets.env"
litellm_nonsecret_file="$root/runtime/nonsecret.env"

test -f "$redis_secret_file" || { echo "Initialize services/redis first" >&2; exit 1; }
test -f "$litellm_secret_file" || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }

password=$(sed -n 's/^REDIS_PASSWORD=//p' "$redis_secret_file" | head -n 1)
test -n "$password" || { echo "REDIS_PASSWORD is missing" >&2; exit 1; }

tmp_secret=$(mktemp)
tmp_nonsecret=$(mktemp)
trap 'rm -f "$tmp_secret" "$tmp_nonsecret"' EXIT HUP INT TERM

awk -v password="$password" '
  /^REDIS_PASSWORD=/ { print "REDIS_PASSWORD=" password; replaced = 1; next }
  { print }
  END { if (!replaced) print "REDIS_PASSWORD=" password }
' "$litellm_secret_file" > "$tmp_secret"

awk '
  /^REDIS_HOST=/ { print "REDIS_HOST=redis"; host = 1; next }
  /^REDIS_PORT=/ { print "REDIS_PORT=6379"; port = 1; next }
  { print }
  END {
    if (!host) print "REDIS_HOST=redis"
    if (!port) print "REDIS_PORT=6379"
  }
' "$litellm_nonsecret_file" > "$tmp_nonsecret"

chmod 600 "$tmp_secret"
mv "$tmp_secret" "$litellm_secret_file"
mv "$tmp_nonsecret" "$litellm_nonsecret_file"
chmod 600 "$litellm_secret_file"

echo "LiteLLM now references shared Redis at redis:6379."
