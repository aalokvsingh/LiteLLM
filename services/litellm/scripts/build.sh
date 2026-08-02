#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
test -f build.env || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }
test -f runtime/nonsecret.env || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }
docker compose --env-file build.env --env-file runtime/nonsecret.env build --pull litellm
