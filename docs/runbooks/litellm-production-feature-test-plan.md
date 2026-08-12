# LiteLLM production feature test plan

## Purpose

This runbook verifies the LiteLLM capabilities currently present in this repository before a production release. It
separates configuration evidence from live runtime evidence and records failures instead of assuming that configured
features work.

Passing every applicable test in this document reduces release risk; it does not prove that the service has no bugs.
Production approval also requires review of the open risks, external-provider behavior, capacity requirements, and
evidence from the target deployment environment.

## Current test scope

| Capability | Implementation | Required evidence |
| --- | --- | --- |
| Reproducible image | LiteLLM 1.93.1 base image pinned by digest | Build and image-contract tests |
| Startup contract | Platform entrypoint delegates to upstream LiteLLM | Default, custom-worker, and invalid-worker tests |
| Docker Compose | `services/litellm/compose.yaml` | Rendered Compose validation and healthy startup |
| PostgreSQL control plane | `DATABASE_URL` | Database health, restart persistence, invalid-credential failure |
| Authentication | Master key and PostgreSQL virtual keys | Positive and negative requests |
| Model aliases | Five public aliases backed by OpenRouter | Model list and completion response |
| Load balancing | Four `chat-free` deployments, `simple-shuffle` | Repeated-request provider distribution evidence |
| Reliability | Bounded retry, cooldown, and ordered fallback | Forced-failure evidence and bounded elapsed time |
| Virtual-key controls | Model allowlist, RPM, TPM, parallel limit, budget | Positive and rejection tests |
| Redis routing | Optional shared router state | Enabled, disabled, and unavailable tests |
| Redis response cache | Exact cache, 600-second TTL | Cache hit, no-store, expiry, and isolation tests |
| Redis auth cache | Optional 300-second virtual-key cache | Enabled/disabled behavior and revocation-delay evidence |
| Health and lifecycle | Liveness plus Compose health check | Startup, stop, restart, and dependency checks |

Not covered by the current implementation: Kubernetes manifests, TLS ingress, Prometheus/Grafana, Langfuse,
guardrails, evaluation publishing, RabbitMQ, semantic caching, and production-grade backup automation.

## Test rules

1. Run the plan in a dedicated test environment, not against production data.
2. Never paste `runtime/secrets.env`, authorization headers, API keys, or database URLs into evidence files.
3. Use a dedicated OpenRouter test key and dedicated LiteLLM virtual keys.
4. Free OpenRouter models can be unavailable or rate-limited. Record provider failures separately from gateway bugs.
5. Do not delete PostgreSQL or Redis volumes during this plan.
6. Save the image ID/digest, Git commit, timestamps, commands, exit codes, sanitized output, and pass/fail result.
7. A test passes only when its stated expected result is observed.

## Prerequisites

- Docker Desktop is running and WSL uses the Docker Desktop engine.
- PostgreSQL and Redis are attached to the external `litellm-platform` Docker network.
- These ignored files exist and contain test credentials:

```text
services/litellm/build.env
services/litellm/runtime/nonsecret.env
services/litellm/runtime/secrets.env
services/postgres/runtime/nonsecret.env
services/postgres/runtime/secrets.env
services/redis/runtime/nonsecret.env
services/redis/runtime/secrets.env
```

- Commands below start from:

```bash
cd ~/LiteLLM-Platform/services/litellm
```

Load only non-secret convenience values into the shell:

```bash
LITELLM_TEST_PORT=$(sed -n 's/^LITELLM_PORT=//p' runtime/nonsecret.env | head -n 1)
LITELLM_TEST_PORT=${LITELLM_TEST_PORT:-4000}
LITELLM_TEST_URL="http://127.0.0.1:${LITELLM_TEST_PORT}"
```

For commands requiring authentication, read the master key without printing it:

```bash
LITELLM_TEST_MASTER_KEY=$(sed -n 's/^LITELLM_MASTER_KEY=//p' runtime/secrets.env | head -n 1)
test -n "$LITELLM_TEST_MASTER_KEY"
```

At the end of a test session:

```bash
unset LITELLM_TEST_MASTER_KEY LITELLM_TEST_URL LITELLM_TEST_PORT
```

## Release evidence record

Complete this before running tests:

```text
Tester:
Date/time (UTC):
Git commit:
Git status reviewed:
Host/WSL version:
Docker version:
Image repository/tag:
Image ID:
Registry digest, if pushed:
LiteLLM version:
PostgreSQL image/version:
Redis image/version:
OpenRouter test account/key identifier (not the secret):
```

## Phase A — static, build, and configuration tests

### LLM-T001 — Validate Docker Compose configuration

**What it tests:** Compose YAML syntax, interpolation, referenced environment files, networks, and service definition.

**Steps:**

```bash
docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  --env-file runtime/secrets.env \
  config --quiet
```

**Expected result:** exit status `0` and no YAML/interpolation error. Do not save unredacted `docker compose config`
output because it can contain secrets.

### LLM-T002 — Build the pinned LiteLLM image

**What it tests:** the Dockerfile builds from the recorded LiteLLM 1.93.1 digest and produces the expected local image.

**Steps:**

```bash
./scripts/build.sh
docker image inspect litellm-service:local \
  --format 'id={{.Id}} created={{.Created}} version={{index .Config.Labels "io.litellm.platform.litellm.version"}}'
```

**Expected result:** build succeeds, the image exists, and the label reports `1.93.1`.

### LLM-T003 — Verify the image contract

**What it tests:** embedded LiteLLM version/config, secret exclusion, entrypoint, default command, worker handling, and
platform labels.

**Steps:**

```bash
./scripts/verify-image.sh litellm-service:local
```

**Expected result:** `Image contract verified for litellm-service:local (LiteLLM 1.93.1).`

### LLM-T004 — Validate model, routing, reliability, and cache configuration

**What it tests:** expected aliases and provider identifiers, bounded retries/timeouts/cooldowns, fallback lists, and
Redis cache template.

**Steps:**

```bash
./scripts/validate-config.sh litellm-service:local
```

**Expected result:** the configuration validation script reports success.

### LLM-T005 — Validate every Redis feature-flag combination

**What it tests:** all-disabled, routing-only, response-only, auth-only, and all-enabled rendering, plus invalid flag
and missing-credential rejection.

**Steps:**

```bash
./scripts/test-feature-flags.sh litellm-service:local
```

**Expected result:** `Redis feature-flag combinations and validation passed.` No password appears in output.

## Phase B — deployment and lifecycle tests

### LLM-T010 — Start dependencies and LiteLLM

**What it tests:** dependency networking, container startup, database migrations, Redis connectivity, and Compose health.

**Steps:**

```bash
docker network inspect litellm-platform >/dev/null

cd ../postgres
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env up -d postgres

cd ../redis
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env up -d redis

cd ../litellm
docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  --env-file runtime/secrets.env \
  up -d --no-build litellm

docker compose ps
docker compose logs --tail=150 litellm
```

**Expected result:** LiteLLM becomes `healthy`; logs show the intended Redis feature states, successful database
startup/migrations, and no repeating credential, DNS, or connection errors.

### LLM-T011 — Verify liveness and authenticated model discovery

**What it tests:** HTTP reachability, liveness, master-key authentication, and model registration.

**Steps:**

```bash
./scripts/smoke-test.sh

curl --fail --silent --show-error \
  -H "Authorization: Bearer $LITELLM_TEST_MASTER_KEY" \
  "$LITELLM_TEST_URL/v1/models" > /tmp/litellm-models.json

for model in chat-free nemotron-free north-code-free gemma-free gpt-oss-free; do
  grep -q "\"id\":\"$model\"" /tmp/litellm-models.json || \
    grep -q "\"id\": \"$model\"" /tmp/litellm-models.json
done
```

**Expected result:** smoke test passes and all five public aliases appear. Delete the non-secret temporary response
after recording the result.

### LLM-T012 — Reject missing and invalid authentication

**What it tests:** unauthenticated callers and incorrect keys cannot use protected APIs.

**Steps:**

```bash
curl --silent --output /tmp/litellm-no-auth.json --write-out '%{http_code}\n' \
  "$LITELLM_TEST_URL/v1/models"

curl --silent --output /tmp/litellm-bad-auth.json --write-out '%{http_code}\n' \
  -H 'Authorization: Bearer deliberately-invalid-test-key' \
  "$LITELLM_TEST_URL/v1/models"
```

**Expected result:** both calls return `401` or `403`, never `200`; responses do not disclose credentials or internal
database details.

### LLM-T013 — Graceful container restart

**What it tests:** normal restart behavior, health recovery, and continued dependency access.

**Steps:**

```bash
docker compose restart litellm

for attempt in $(seq 1 30); do
  curl --fail --silent "$LITELLM_TEST_URL/health/liveliness" >/dev/null && break
  sleep 2
done

docker compose ps litellm
./scripts/smoke-test.sh
```

**Expected result:** the service returns to `healthy` within the allowed startup window and authenticated discovery
still succeeds.

## Phase C — model routing and reliability tests

### LLM-T020 — Complete a request through the load-balanced alias

**What it tests:** OpenAI-compatible request handling, OpenRouter connectivity, and the `chat-free` deployment group.

**Steps:**

```bash
curl --fail-with-body --silent --show-error \
  -D /tmp/litellm-chat.headers \
  -o /tmp/litellm-chat.json \
  -X POST "$LITELLM_TEST_URL/v1/chat/completions" \
  -H "Authorization: Bearer $LITELLM_TEST_MASTER_KEY" \
  -H 'Content-Type: application/json' \
  -d '{
    "model":"chat-free",
    "messages":[{"role":"user","content":"Reply with exactly: gateway-ok"}],
    "temperature":0,
    "max_tokens":20,
    "cache":{"no-store":true}
  }'
```

**Expected result:** HTTP `200`, a valid chat-completion JSON object, a non-empty assistant message, and usage metadata
when supplied by the provider. Sanitize prompt/response data before retaining evidence.

### LLM-T021 — Verify each direct model alias

**What it tests:** each public alias can be requested without exposing provider identifiers to clients.

**Steps:** run the LLM-T020 request once for each alias below, changing only `model`:

```text
nemotron-free
north-code-free
gemma-free
gpt-oss-free
```

**Expected result:** each request either returns HTTP `200`, or records a clearly classified external free-provider
availability/rate-limit failure. A provider outage does not count as passing gateway functionality; rerun when the
provider is available.

### LLM-T022 — Demonstrate load distribution

**What it tests:** repeated `chat-free` requests are distributed among available deployments.

**Steps:** send at least 40 unique, non-cached requests using the LLM-T020 format. Add a unique sequence number to each
prompt and retain sanitized response headers/log fields that identify the selected deployment. Summarize counts per
provider/model.

**Expected result:** at least two healthy deployments receive requests. No single deployment receives every request
unless the others are demonstrably unavailable/cooling down. Record the sample size and distribution; do not infer
statistical fairness from a small sample.

### LLM-T023 — Demonstrate ordered fallback and bounded retry

**What it tests:** failure of a primary deployment moves to an allowed fallback, attempts are bounded, and the request
does not loop indefinitely.

**Steps:** perform this only in an isolated test configuration. Temporarily substitute an invalid provider model/API
base for one direct alias while retaining its fallback list, rebuild a test-only image tag, start it on a separate
port, and call that alias once. Capture sanitized logs showing primary failure and fallback selection. Measure total
elapsed time. Restore the original configuration and remove only the test container/image after evidence is saved.

**Expected result:** the primary failure is classified, no more than the configured retry/fallback attempts occur, an
allowed fallback returns success when available, and elapsed time remains within the sum of configured bounded
timeouts. The normal service configuration remains unchanged after cleanup.

## Phase D — Redis tests

### LLM-T030 — Verify Redis-enabled startup and cache health

**What it tests:** all three currently enabled flags are effective and LiteLLM can authenticate to Redis.

**Steps:**

```bash
grep '^FEATURE_.*_ENABLED=' runtime/nonsecret.env
docker compose logs litellm 2>&1 | grep '^feature=' | tail -n 3

curl --fail --silent --show-error \
  -H "Authorization: Bearer $LITELLM_TEST_MASTER_KEY" \
  "$LITELLM_TEST_URL/cache/ping"
```

**Expected result:** the desired flags and startup logs say `enabled=true`; cache ping reports a successful Redis ping
and cache set operation. Redact any unexpected connection details before saving output.

### LLM-T031 — Verify an exact response-cache hit

**What it tests:** an identical eligible request is served from Redis rather than invoking OpenRouter twice.

**Steps:** create one request body containing a unique, non-sensitive marker. Send that exact body twice with the
master key, recording headers separately. Do not include `cache.no-store`.

```bash
curl --fail-with-body --silent --show-error -D /tmp/cache-first.headers \
  -o /tmp/cache-first.json -X POST "$LITELLM_TEST_URL/v1/chat/completions" \
  -H "Authorization: Bearer $LITELLM_TEST_MASTER_KEY" -H 'Content-Type: application/json' \
  -d '{"model":"chat-free","messages":[{"role":"user","content":"cache-test-unique-marker"}],"temperature":0,"max_tokens":10}'

curl --fail-with-body --silent --show-error -D /tmp/cache-second.headers \
  -o /tmp/cache-second.json -X POST "$LITELLM_TEST_URL/v1/chat/completions" \
  -H "Authorization: Bearer $LITELLM_TEST_MASTER_KEY" -H 'Content-Type: application/json' \
  -d '{"model":"chat-free","messages":[{"role":"user","content":"cache-test-unique-marker"}],"temperature":0,"max_tokens":10}'

diff -u /tmp/cache-first.json /tmp/cache-second.json
grep -i 'cache' /tmp/cache-second.headers
```

**Expected result:** both calls return `200`, response bodies match, the second response contains LiteLLM cache-hit
evidence, and sanitized logs show only one provider request.

### LLM-T032 — Verify per-request `no-store`

**What it tests:** clients can prevent sensitive or non-repeatable responses from being stored.

**Steps:** repeat LLM-T031 with a new marker and add this field to both request bodies:

```json
"cache":{"no-store":true}
```

**Expected result:** both calls reach the provider, and neither response reports a cache hit. Confirm with sanitized
provider-call logs rather than relying only on response-body differences.

### LLM-T033 — Verify Redis-disabled operation

**What it tests:** LiteLLM has no Redis dependency when all three platform flags are disabled.

**Steps:** use a separate test env file or isolated Compose project with all three flags set to `false` and Redis
values omitted. Start the same image on a different host port while Redis is unavailable to that test container. Run
LLM-T011 and LLM-T020 against the isolated port.

**Expected result:** startup logs show all three features disabled, the rendered configuration has no Redis host or
password, liveness/model discovery succeeds, and an uncached completion succeeds. No Redis connection error repeats.

### LLM-T034 — Verify enabled Redis dependency failure and recovery

**What it tests:** bounded behavior when Redis refuses connections and recovery after Redis returns.

**Steps:** run in an isolated test environment. Enable the desired Redis features, point `REDIS_HOST` at a deliberately
unreachable test hostname or stop only the isolated Redis instance, then observe startup and request behavior for at
least two configured timeout windows. Restore Redis and repeat liveness, cache ping, and one completion.

**Expected result:** failures are explicit and bounded, logs do not expose the password, provider requests are not
duplicated because of Redis failure, and the service/cache recovers after Redis returns. Record actual fail-open or
fail-closed behavior for each feature; this result is required before multi-replica release.

## Phase E — PostgreSQL, virtual-key, limit, and budget tests

### LLM-T040 — Generate a restricted test virtual key

**What it tests:** PostgreSQL-backed key creation with model, budget, RPM, TPM, and parallel-request controls.

**Steps:** choose deliberately low test limits, run the helper, and capture the returned key directly into a protected
temporary file or password manager. Never put it in shell history or committed evidence.

```bash
umask 077
MONTHLY_BUDGET=0.01 RPM_LIMIT=3 TPM_LIMIT=200 MAX_PARALLEL_REQUESTS=1 \
  ./scripts/create-key.sh > /tmp/litellm-test-key-response.json
```

Extract the generated key using an approved JSON tool without printing it, then store it only in a shell variable:

```bash
LITELLM_TEST_VIRTUAL_KEY=$(jq -r '.key' /tmp/litellm-test-key-response.json)
test -n "$LITELLM_TEST_VIRTUAL_KEY" && test "$LITELLM_TEST_VIRTUAL_KEY" != null
```

**Expected result:** key creation succeeds and returned metadata contains the requested alias allowlist and limits.
Delete the response file after extracting sanitized evidence.

### LLM-T041 — Verify virtual-key positive authentication

**What it tests:** an application can use its own virtual key rather than the master key.

**Steps:** call `/v1/models` and one allowed alias using `LITELLM_TEST_VIRTUAL_KEY` in place of the master key.

**Expected result:** both requests are authenticated; the completion returns `200` while limits and budget remain.

### LLM-T042 — Reject an unauthorized model

**What it tests:** a virtual key cannot access models outside its allowlist.

**Steps:** create a second test key allowing only `north-code-free`, then request `gemma-free` with that key.

**Expected result:** HTTP `400`, `401`, or `403` with an authorization/model-access error; no provider call occurs.

### LLM-T043 — Enforce RPM limit

**What it tests:** more requests than the key's configured RPM are rejected.

**Steps:** create a dedicated key with `RPM_LIMIT=2` and adequate TPM/budget, then send three quick non-cached requests
within one minute. Record HTTP codes and timestamps.

**Expected result:** requests within the allowance can succeed and the excess request returns `429`. Provider
availability failures must be separated from rate-limit evidence. Wait for the rate window before reusing the key.

### LLM-T044 — Enforce TPM limit

**What it tests:** token consumption above the configured TPM is rejected.

**Steps:** create a dedicated key with a low but valid TPM and adequate RPM/budget. Send a request whose declared
maximum plus input exceeds that limit, followed by a small control request.

**Expected result:** the over-limit request is rejected according to LiteLLM 1.93.1 behavior and does not reach the
provider. Record whether enforcement uses estimated/requested or actual tokens.

### LLM-T045 — Enforce maximum parallel requests

**What it tests:** a key with `max_parallel_requests=1` cannot execute two simultaneous provider calls.

**Steps:** use two terminal sessions or a controlled test client to launch two slow, non-cached requests at the same
instant with the same dedicated key.

**Expected result:** at most one request enters the provider path; the excess concurrent request is rejected with the
documented limit response. Record both HTTP codes and timestamps.

### LLM-T046 — Enforce budget and persist spend

**What it tests:** nominal configured model costs update PostgreSQL spend and fail-closed budget enforcement rejects
requests after exhaustion.

**Steps:** create a dedicated key with a budget small enough to exhaust using the configured nominal prices. Make
non-cached requests, query key/spend information through the authenticated LiteLLM administrative interface, and
continue until the budget is exceeded.

**Expected result:** spend increases, survives LiteLLM restart, and subsequent requests are rejected without a provider
call after the budget is exhausted. Because provider-reported usage and asynchronous spend updates can vary, record
request IDs, timestamps, and observed accounting delay.

### LLM-T047 — Verify PostgreSQL persistence across gateway restart

**What it tests:** virtual keys and spend are stored in PostgreSQL rather than only in container memory.

**Steps:** record sanitized metadata for a test virtual key, restart only LiteLLM, then repeat LLM-T041 and query its
spend metadata again.

**Expected result:** the key remains valid and its accumulated spend/limits remain present after gateway restart.

### LLM-T048 — Verify PostgreSQL invalid-credential behavior

**What it tests:** startup failure is clear and bounded when database authentication is wrong.

**Steps:** use a separate test container/environment with a deliberately invalid `DATABASE_URL`; do not change the
working database password. Capture startup exit status and sanitized logs, then remove the isolated test container.

**Expected result:** the test service does not report healthy, logs identify database authentication/configuration
failure without printing the password, and the normal service remains unaffected.

## Phase F — security, isolation, and operational checks

### LLM-T050 — Verify secrets are absent from the image and Git diff

**What it tests:** runtime secrets were not baked into the image or added to tracked changes.

**Steps:**

```bash
docker run --rm --entrypoint sh litellm-service:local -ec \
  'test ! -e /app/.env; test ! -e /app/runtime/secrets.env; test ! -e /.env'

git status --short
git diff --check
git diff -- . ':!services/postgres' | \
  grep -E 'sk-[A-Za-z0-9_-]{12,}|Bearer [A-Za-z0-9_-]{12,}' && exit 1 || true
```

**Expected result:** no runtime secret file exists in the image, diff check succeeds, and no real-looking key is found.
Manually inspect tracked environment examples to confirm they contain placeholders only.

### LLM-T051 — Review network exposure

**What it tests:** operators understand the current clear-text host binding before production approval.

**Steps:**

```bash
docker port litellm-service-litellm-1
docker network inspect litellm-platform
```

**Expected result:** actual bindings and attached containers match the approved design. The current Compose file binds
LiteLLM on `0.0.0.0`; production release is blocked until an approved TLS/authentication ingress and firewall boundary
are verified, or the binding is restricted.

### LLM-T052 — Verify cache separation between virtual keys

**What it tests:** one tenant/key cannot receive another tenant's cached response when key/team isolation requires
separation.

**Steps:** create two test virtual keys representing separate applications/teams. Send the same eligible request with
key A and then key B while capturing cache headers and sanitized logs.

**Expected result:** behavior matches the approved cache-isolation policy. If key B receives key A's cache entry and
cross-key sharing was not explicitly approved, fail the release and isolate namespaces/keys before proceeding.

### LLM-T053 — Review logs for sensitive data

**What it tests:** normal, rejected, cached, fallback, and dependency-failure logs do not expose prohibited data.

**Steps:** after completing the plan, inspect LiteLLM, PostgreSQL, and Redis logs for authorization values, provider
keys, database URLs with passwords, Redis passwords, raw test prompts/responses, and personal identifiers.

**Expected result:** secrets are absent. Any raw prompt/response capture is treated as a release-blocking privacy issue
unless explicitly approved, documented, and protected.

## Cleanup

1. Revoke all test virtual keys through the approved LiteLLM administrative procedure and record confirmation. Do not
   use an unverified deletion endpoint or delete database rows directly.
2. Delete protected temporary response/header files:

```bash
rm -f /tmp/litellm-models.json \
  /tmp/litellm-no-auth.json /tmp/litellm-bad-auth.json \
  /tmp/litellm-chat.headers /tmp/litellm-chat.json \
  /tmp/cache-first.headers /tmp/cache-first.json \
  /tmp/cache-second.headers /tmp/cache-second.json \
  /tmp/litellm-test-key-response.json
```

3. Restore the standard test runtime flags and restart LiteLLM if an isolated test changed them.
4. Remove only temporary test containers/images created by this plan. Preserve PostgreSQL and Redis volumes.
5. Unset secret shell variables.

## Test result template

Copy one block per test into the release evidence record:

```text
Test ID/title:
Started (UTC):
Finished (UTC):
Environment/image ID:
Commands executed:
Exit statuses:
Expected result:
Actual result (sanitized):
PASS / FAIL / BLOCKED / NOT RUN:
Defect or external incident reference:
Evidence location:
Tester:
Reviewer:
```

## Production release gates

### Mandatory pass

- LLM-T001 through LLM-T005
- LLM-T010 through LLM-T013
- LLM-T020 and direct aliases required by production workloads
- LLM-T023 bounded fallback behavior
- LLM-T030 through LLM-T034 for every enabled Redis feature
- LLM-T040 through LLM-T048 for every released virtual-key/limit/budget capability
- LLM-T050 through LLM-T053
- Registry digest recorded and deployed image matches that digest
- No unresolved critical/high security or tenant-isolation defect
- Rollback procedure executed successfully in a non-production environment

### Additional gates before multiple replicas or Kubernetes

- Multi-replica routing/cooldown coordination
- Distributed RPM/TPM/concurrency enforcement under load
- Cache tenant isolation
- Redis refusal, timeout, restart, and recovery
- PostgreSQL refusal, timeout, restart, persistence, backup, and restore
- Readiness/startup probe behavior and graceful termination
- Load, stress, soak, and capacity tests with agreed SLOs
- TLS ingress, network policy, secret injection, and pod security checks

## Current known release blockers and limitations

- Free OpenRouter endpoints do not provide a production availability guarantee.
- Load distribution and exact provider-call counts still require repeatable automated evidence.
- Redis and PostgreSQL outage/recovery behavior has not yet been fully exercised.
- Rate-limit, budget, concurrency, negative-authentication, and tenant-isolation tests are not automated yet.
- Compose exposes port 4000 on all host interfaces without TLS.
- Kubernetes manifests and target-cluster evidence do not exist yet.
- Prometheus/Grafana and independent Langfuse tracing are not implemented.
- Database backup/restore and disaster recovery remain untested.

Until the applicable mandatory gates pass with reviewed evidence, keep the LiteLLM capability state as
**READY FOR TEST**, not **READY FOR RELEASE** or **RELEASED**.
