#!/usr/bin/env sh
set -eu

service_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$service_dir"

if [ ! -f runtime/nonsecret.env ] || [ ! -f runtime/secrets.env ]; then
  printf 'Missing runtime configuration. Run ./scripts/init-local.sh first.\n' >&2
  exit 1
fi

docker network inspect litellm-platform >/dev/null 2>&1 || docker network create litellm-platform >/dev/null
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env up -d redis
