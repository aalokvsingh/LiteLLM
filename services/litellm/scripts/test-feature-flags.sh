#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
image=${1:-litellm-service:local}
docker image inspect "$image" >/dev/null

assert_config() {
  expected_routing=$1
  expected_response=$2
  expected_auth=$3
  shift 3

  docker run --rm \
    -e "FEATURE_REDIS_ROUTING_ENABLED=$expected_routing" \
    -e "FEATURE_RESPONSE_CACHE_ENABLED=$expected_response" \
    -e "FEATURE_REDIS_AUTH_CACHE_ENABLED=$expected_auth" \
    "$@" \
    --entrypoint sh "$image" -ec '
      python /app/platform/render-config.py /app/config.yaml /tmp/rendered.yaml
      python - "$FEATURE_REDIS_ROUTING_ENABLED" "$FEATURE_RESPONSE_CACHE_ENABLED" "$FEATURE_REDIS_AUTH_CACHE_ENABLED" <<"PY"
import sys, yaml
config = yaml.safe_load(open("/tmp/rendered.yaml"))
routing, response, auth = (value == "true" for value in sys.argv[1:])
router = config["router_settings"]
settings = config["litellm_settings"]
assert ("redis_host" in router) is routing
assert settings["enable_redis_auth_cache"] is auth
assert settings["cache"] is (response or auth)
if response or auth:
    assert settings["cache_params"]["type"] == "redis"
if auth and not response:
    assert settings["cache_params"]["supported_call_types"] == []
if not response and not auth:
    assert "cache_params" not in settings
PY
    '
}

# Disabled mode proves Redis configuration and credentials are not required.
assert_config false false false

redis_env='-e REDIS_HOST=redis -e REDIS_PORT=6379 -e REDIS_PASSWORD=test-only-password'
# shellcheck disable=SC2086
assert_config true false false $redis_env
# shellcheck disable=SC2086
assert_config false true false $redis_env
# shellcheck disable=SC2086
assert_config false false true $redis_env
# shellcheck disable=SC2086
assert_config true true true $redis_env

if docker run --rm \
  -e FEATURE_RESPONSE_CACHE_ENABLED=true \
  --entrypoint python "$image" \
  /app/platform/render-config.py /app/config.yaml /tmp/rendered.yaml 2>&1 |
  grep -q 'required configuration is missing'; then
  :
else
  echo 'Missing Redis configuration did not fail as expected' >&2
  exit 1
fi

if docker run --rm \
  -e FEATURE_RESPONSE_CACHE_ENABLED=maybe \
  --entrypoint python "$image" \
  /app/platform/render-config.py /app/config.yaml /tmp/rendered.yaml 2>&1 |
  grep -q 'must be true or false'; then
  :
else
  echo 'Invalid feature flag did not fail as expected' >&2
  exit 1
fi

echo 'Redis feature-flag combinations and validation passed.'
