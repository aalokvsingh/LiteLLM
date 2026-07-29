#!/usr/bin/env sh
set -eu

# Creates a production-style LiteLLM virtual key with model access, a monthly
# budget, RPM/TPM limits, and a concurrency limit.
#
# Optional environment overrides:
#   BASE_URL=http://localhost:4000
#   MONTHLY_BUDGET=10
#   RPM_LIMIT=30
#   TPM_LIMIT=30000
#   MAX_PARALLEL_REQUESTS=5

BASE_URL="${BASE_URL:-http://localhost:4000}"
MONTHLY_BUDGET="${MONTHLY_BUDGET:-10}"
RPM_LIMIT="${RPM_LIMIT:-30}"
TPM_LIMIT="${TPM_LIMIT:-30000}"
MAX_PARALLEL_REQUESTS="${MAX_PARALLEL_REQUESTS:-5}"

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
env_file="$script_dir/../.env"

if [ ! -f "$env_file" ]; then
  echo "Missing $env_file. Copy .env.example to .env first." >&2
  exit 1
fi

master_key=$(sed -n 's/^LITELLM_MASTER_KEY=//p' "$env_file" | head -n 1)
if [ -z "$master_key" ]; then
  echo "LITELLM_MASTER_KEY is missing or empty in .env." >&2
  exit 1
fi

curl --fail-with-body --silent --show-error \
  --request POST "$BASE_URL/key/generate" \
  --header "Authorization: Bearer $master_key" \
  --header "Content-Type: application/json" \
  --data "{
    \"key_alias\": \"local-app\",
    \"models\": [\"chat-free\", \"gemma-26b-free\", \"gemma-31b-free\", \"openrouter-free\"],
    \"max_budget\": $MONTHLY_BUDGET,
    \"budget_duration\": \"30d\",
    \"rpm_limit\": $RPM_LIMIT,
    \"tpm_limit\": $TPM_LIMIT,
    \"max_parallel_requests\": $MAX_PARALLEL_REQUESTS
  }"

printf '\n'
