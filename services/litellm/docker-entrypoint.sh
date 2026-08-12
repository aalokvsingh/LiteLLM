#!/bin/sh
set -eu

workers=${LITELLM_WORKERS:-2}
case "$workers" in
  ''|*[!0-9]*|0)
    printf 'LITELLM_WORKERS must be a positive integer; received %s\n' "$workers" >&2
    exit 64
    ;;
esac

# Allow explicit CLI arguments to take precedence for diagnostic commands and
# intentional Kubernetes args overrides. Normal deployments should configure
# workers through LITELLM_WORKERS.
for argument in "$@"; do
  case "$argument" in
    --num_workers|--num_workers=*|--help|-h|--version)
      exec /app/docker/prod_entrypoint.sh "$@"
      ;;
  esac
done

python /app/platform/render-config.py /app/config.yaml /tmp/litellm-config.yaml

exec /app/docker/prod_entrypoint.sh "$@" --num_workers "$workers"
