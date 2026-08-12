#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
env_file="$root/build.env"
test -f "$env_file" || { echo "Run ./scripts/init-local.sh first" >&2; exit 1; }

repository=$(sed -n 's/^IMAGE_REPOSITORY=//p' "$env_file" | head -n 1)
tag=$(sed -n 's/^IMAGE_TAG=//p' "$env_file" | head -n 1)
expected_version=$(sed -n 's/^LITELLM_VERSION=//p' "$env_file" | head -n 1)
image="${repository}:${tag}"

test -n "$repository"
test -n "$tag"
test -n "$expected_version"
docker image inspect "$image" >/dev/null

actual_version=$(docker run --rm --entrypoint python "$image" -c \
  'import importlib.metadata as metadata; print(metadata.version("litellm"))')
test "$actual_version" = "$expected_version"

entrypoint=$(docker image inspect "$image" --format '{{json .Config.Entrypoint}}')
command=$(docker image inspect "$image" --format '{{json .Config.Cmd}}')
test "$entrypoint" = '["/app/platform/docker-entrypoint.sh"]'
test "$command" = '["--config","/tmp/litellm-config.yaml","--port","4000"]'

test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT HUP INT TERM
printf '#!/bin/sh\nprintf "%%s\\n" "$@"\n' > "$test_dir/prod_entrypoint.sh"
chmod 755 "$test_dir/prod_entrypoint.sh"

default_arguments=$(docker run --rm \
  -v "$test_dir/prod_entrypoint.sh:/app/docker/prod_entrypoint.sh:ro" \
  "$image")
test "$default_arguments" = "--config
/tmp/litellm-config.yaml
--port
4000
--num_workers
2"

custom_arguments=$(docker run --rm \
  -e LITELLM_WORKERS=5 \
  -v "$test_dir/prod_entrypoint.sh:/app/docker/prod_entrypoint.sh:ro" \
  "$image" --config /custom/config.yaml --port 4100)
test "$custom_arguments" = "--config
/custom/config.yaml
--port
4100
--num_workers
5"

explicit_arguments=$(docker run --rm \
  -e LITELLM_WORKERS=5 \
  -v "$test_dir/prod_entrypoint.sh:/app/docker/prod_entrypoint.sh:ro" \
  "$image" --config /custom/config.yaml --num_workers 3)
test "$explicit_arguments" = "--config
/custom/config.yaml
--num_workers
3"

if docker run --rm -e LITELLM_WORKERS=invalid "$image" --config /app/config.yaml 2>&1 |
  grep -q 'LITELLM_WORKERS must be a positive integer'; then
  :
else
  echo 'Invalid worker-count validation did not fail as expected' >&2
  exit 1
fi

echo "Image contract verified for $image (LiteLLM $actual_version)."
