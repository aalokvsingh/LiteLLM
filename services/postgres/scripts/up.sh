#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"

test -f runtime/nonsecret.env || { echo "Run ./scripts/init.sh first" >&2; exit 1; }
test -f runtime/secrets.env || { echo "Run ./scripts/init.sh first" >&2; exit 1; }

docker compose --env-file runtime/nonsecret.env up -d
docker compose --env-file runtime/nonsecret.env ps

