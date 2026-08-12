# LiteLLM runtime test evidence — 2026-08-12

## Environment

```text
Date: 2026-08-12
Environment: Local WSL with Docker Desktop engine
Docker client/server: 29.6.2 / 29.6.2
LiteLLM image: litellm-service:local
Rebuilt image ID: sha256:a57edf35e1d3c34a4514fe2e35686cde7d3b648918695efc4c5b1ad79e6d3947
LiteLLM version: 1.93.1
PostgreSQL image: postgres:17.10
Redis image: redis:7.4.5-alpine
Network: litellm-platform bridge network
Redis feature flags: routing=true, response cache=true, auth cache=true
```

No secrets, authorization values, raw database URLs, or provider response bodies are retained in this record.

## Results

| Test | Result | Runtime evidence |
| --- | --- | --- |
| T001 Compose validation | PASS | `docker compose config --quiet` exited successfully. |
| T002 pinned image build | PASS | Build resolved the recorded LiteLLM 1.93.1 GHCR digest; rebuilt image ID recorded above. |
| T003 image contract | PASS | Version, config, entrypoint, command, worker validation, and secret exclusion passed. |
| T004 LiteLLM config validation | PASS | Model aliases, routing, fallbacks, retries, and Redis cache template passed assertions. |
| T005 Redis flag matrix | PASS | Disabled, routing-only, response-only, auth-only, and all-enabled rendering passed; invalid/missing values were rejected. |
| T010 dependency/startup state | PASS | LiteLLM, PostgreSQL, and Redis were healthy on the same network. |
| T011 liveness/model discovery | PASS | Liveness and authenticated `/v1/models` succeeded; all five public aliases were present. |
| T012 invalid authentication | PASS | Missing and deliberately invalid authorization both returned HTTP 401. |
| T013 restart recovery | PASS | LiteLLM restarted and returned authenticated API responses; startup convergence took longer than basic liveness. |
| T020 load-balanced completion | PASS | `chat-free` returned a valid OpenAI-compatible chat-completion response. |
| T021 direct aliases | PASS | Nemotron, North Code, Gemma, and GPT-OSS aliases each returned HTTP 200. |
| T022 load distribution | NOT RUN | Requires at least 40 unique provider calls and an approved quota/load window. |
| T023 fallback/retry | PASS | Isolated invalid North primary produced failure evidence; an allowed fallback returned HTTP 200 in 3 seconds. |
| T030 Redis cache health | PASS | Authenticated `/cache/ping` returned valid success JSON. |
| T031 exact response cache | PASS | Identical request bodies matched and the second response contained `x-litellm-cache-key`. |
| T032 request `no-store` | PASS | Repeated `no-store` request did not return a cache header. Exact provider-call count was not independently instrumented. |
| T033 all Redis features disabled | PASS | Same image started on port 4001 without Redis configuration; authenticated models returned 200 and no Redis connection errors appeared. |
| T034 Redis DNS failure | PARTIAL | Isolated gateway remained live; models returned 200; cache ping returned 503 immediately; error was logged without secret leakage. Recovery/provider-call count remain untested. |
| T040 restricted virtual key | PASS | PostgreSQL-backed key was generated with model, RPM, TPM, concurrency, and budget metadata. |
| T041 virtual-key authentication | PASS | Restricted virtual key authenticated successfully. |
| T042 model authorization | PASS | Key limited to North Code was denied Gemma access with HTTP 403; logs recorded authorization rejection. |
| T043 RPM enforcement | PASS | Two allowed requests returned 200 and the third returned HTTP 429 with limit/reset evidence. |
| T044 TPM enforcement | NOT RUN | Needs a dedicated key and version-specific requested-versus-actual token assertion. |
| T045 parallel request limit | NOT RUN | Needs controlled simultaneous slow requests. |
| T046 budget/spend enforcement | NOT RUN | Needs controlled spend exhaustion and accounting-delay observation. |
| T047 key persistence | PASS | The restricted key authenticated and enforced controls after LiteLLM restart; test key was deleted afterward. |
| T048 invalid PostgreSQL credentials | PASS | Isolated instance stayed unavailable and reported Prisma P1000 after about 34 seconds without logging the test password. |
| T050 image/Git secret check | PASS | Runtime secret files were absent from image; diff formatting and secret-pattern checks passed. |
| T051 network exposure | BLOCKED | LiteLLM binds `0.0.0.0:4000`; no production TLS ingress/firewall evidence exists. |
| T052 cache tenant isolation | NOT RUN | Requires two approved tenant/team keys and an explicit cache-isolation policy. |
| T053 sensitive log review | PASS/PARTIAL | Exact current master, provider, Redis, and database values were absent. Broader privacy review remains required. |

## Operational observations

1. Basic liveness becomes available before all authenticated control-plane behavior is fully converged after restart.
   Kubernetes should use a readiness check that proves required dependencies/control-plane access, not liveness alone.
2. Enabled Redis DNS failure did not stop the gateway or model discovery. `/cache/ping` failed quickly with HTTP 503.
3. PostgreSQL invalid credentials took approximately 34 seconds to surface as Prisma P1000; the configured database
   connection timeout is 60 seconds.
4. Free OpenRouter endpoints all responded during this test window, but this is not an availability guarantee.
5. Test virtual keys and isolated containers were cleaned up; persistent database/Redis volumes were not changed.

## Release decision

```text
Status: READY FOR TEST
Production release: NOT APPROVED
```

Blocking evidence before production release:

- T022 load-distribution evidence under an approved quota window.
- T034 Redis recovery and exact provider-call-count evidence.
- T044 TPM enforcement.
- T045 parallel-request enforcement.
- T046 budget exhaustion, accounting, and persistence.
- T052 tenant cache isolation.
- TLS ingress/firewall boundary for the `0.0.0.0:4000` exposure.
- Load, stress, soak, backup/restore, and target Kubernetes evidence where those deployment modes are required.
