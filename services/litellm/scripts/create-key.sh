#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
master_key=$(sed -n 's/^LITELLM_MASTER_KEY=//p' "$root/runtime/secrets.env" | head -n 1)
port=$(sed -n 's/^LITELLM_PORT=//p' "$root/runtime/nonsecret.env" | head -n 1)

curl --fail-with-body --silent --show-error \
  -X POST "http://127.0.0.1:${port:-4000}/key/generate" \
  -H "Authorization: Bearer $master_key" \
  -H 'Content-Type: application/json' \
  -d "{
    \"key_alias\": \"local-app\",
    \"models\": [\"chat-free\", \"nemotron-free\", \"north-code-free\", \"gemma-free\", \"gpt-oss-free\"],
    \"max_budget\": ${MONTHLY_BUDGET:-10},
    \"budget_duration\": \"30d\",
    \"rpm_limit\": ${RPM_LIMIT:-30},
    \"tpm_limit\": ${TPM_LIMIT:-30000},
    \"max_parallel_requests\": ${MAX_PARALLEL_REQUESTS:-5}
  }"
printf '\n'
