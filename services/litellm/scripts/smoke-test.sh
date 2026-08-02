#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nonsecret="$root/runtime/nonsecret.env"
secrets="$root/runtime/secrets.env"

port=$(sed -n 's/^LITELLM_PORT=//p' "$nonsecret" | head -n 1)
master_key=$(sed -n 's/^LITELLM_MASTER_KEY=//p' "$secrets" | head -n 1)
base_url="http://127.0.0.1:${port:-4000}"

curl --fail --silent --show-error "$base_url/health/liveliness" >/dev/null
curl --fail --silent --show-error \
  -H "Authorization: Bearer $master_key" \
  "$base_url/v1/models" >/dev/null
echo "Health and authenticated model-list smoke tests passed."

