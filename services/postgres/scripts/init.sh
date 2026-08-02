#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nonsecret="$root/runtime/nonsecret.env"
secrets="$root/runtime/secrets.env"

[ -f "$nonsecret" ] || cp "$root/runtime/nonsecret.env.example" "$nonsecret"

if [ ! -f "$secrets" ]; then
  umask 077
  if command -v openssl >/dev/null 2>&1; then
    password=$(openssl rand -hex 32)
  else
    password=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 48)
  fi
  printf 'POSTGRES_PASSWORD=%s\n' "$password" > "$secrets"
fi

chmod 600 "$secrets"

if ! docker network inspect litellm-platform >/dev/null 2>&1; then
  docker network create litellm-platform >/dev/null
fi

echo "PostgreSQL runtime files and private Docker network are ready."
echo "Credentials are stored in runtime/nonsecret.env and runtime/secrets.env."

