#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
env_file="$root/build.env"
test -f "$env_file" || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }

repository=$(sed -n 's/^IMAGE_REPOSITORY=//p' "$env_file" | head -n 1)
tag=$(sed -n 's/^IMAGE_TAG=//p' "$env_file" | head -n 1)
image="${repository}:${tag}"

docker image inspect "$image" >/dev/null
docker push "$image"
docker image inspect "$image" --format '{{index .RepoDigests 0}}'
