#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
test -f build.env || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }
test -f runtime/nonsecret.env || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }
test -f runtime/secrets.env || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }

# --no-build guarantees this command runs the already-built/pulled image.
docker compose --env-file build.env --env-file runtime/nonsecret.env up -d --no-build litellm
docker compose --env-file build.env --env-file runtime/nonsecret.env ps litellm
