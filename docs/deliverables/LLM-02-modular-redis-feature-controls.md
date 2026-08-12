# LLM-02 — Modular Redis feature controls

## Deliverable

```text
Deliverable ID: LLM-02
Track: LiteLLM
Name: Modular Redis feature controls
Capability added: Independent startup controls for Redis routing, response caching, and authentication caching
Current state: Implemented and locally validated
Target state: One image configurable for Redis-enabled or Redis-independent Docker and Kubernetes workloads
Feature flag: FEATURE_REDIS_ROUTING_ENABLED, FEATURE_RESPONSE_CACHE_ENABLED, FEATURE_REDIS_AUTH_CACHE_ENABLED
Dependencies: Shared Redis only when at least one flag is enabled
```

## Before and after

Before, Redis routing and both cache uses were baked into `config.yaml`; globally disabling them required changing and
rebuilding the image. After, the platform entrypoint renders an ephemeral `/tmp/litellm-config.yaml`. All flags default
to false for new environments. Disabled configuration omits Redis connection/cache configuration and needs no Redis
secret; enabled configuration validates its dependency before starting LiteLLM.

## Scope and architecture

In scope: strict boolean parsing, independent Redis routing/response/auth controls, startup validation, disabled and
enabled configuration tests, CI coverage, Compose/ConfigMap templates, startup state logs, and operator documentation.

Out of scope: Kubernetes manifests, Redis high availability, semantic caching, Redis outage/load testing, and feature
controls for later Langfuse, guardrails, evaluation, Prometheus, or MCP deliverables.

The source `config.yaml` remains immutable in the image. `docker-entrypoint.sh` renders it on each container startup
and then delegates to LiteLLM's upstream production entrypoint. Authentication-only mode initializes LiteLLM's Redis
cache client but sets `supported_call_types: []`, preventing LLM response caching.

## Configuration and feature behavior

- Enabled: an enabled capability is rendered into LiteLLM configuration; Redis host, port, and password are required.
- Disabled: its settings are removed; when all flags are false no Redis client or credentials are required.
- Misconfigured: invalid booleans, missing Redis values, or an invalid port fail before LiteLLM with exit status 78.
- Dependency unavailable: enabled startup configuration succeeds, but LiteLLM/Redis runtime recovery remains to be
  exercised; disabled mode has no Redis dependency.
- Restart: required because flags are evaluated once at container startup.

## Security and privacy

No secrets are introduced. The renderer logs only feature names and boolean state. It never logs the Redis password.
Response caching can export prompts/responses to Redis when enabled, so it defaults off and request-level `no-store`
remains available. Auth-cache entries and response keys require tenant-isolation testing before multi-tenant release.

## Files changed

- Added `render-config.py` and `scripts/test-feature-flags.sh`.
- Updated the image entrypoint/default config path, Compose environment, runtime example, CI, README, and architecture
  registers.

## Test plan and evidence

```text
Python and shell syntax: passed
Docker Compose config: passed
Pinned image build and image contract: passed
All-disabled, routing-only, response-only, auth-only, and all-enabled rendering: passed
Missing Redis configuration and invalid boolean rejection: passed
Enabled local gateway health and Redis cache ping: passed
Disabled rendered configuration: passed; independent runtime startup evidence remains required
```

Rollback: deploy the preceding image digest, or set all three flags to false and restart. Retain PostgreSQL and Redis
volumes; rollback requires no data deletion.

Known limitations: Redis DNS/refusal/timeout/restart behavior, streaming cache behavior, multi-pod coordination,
tenant isolation, and production Kubernetes deployment remain untested.

Acceptance criteria are met at configuration and image-test level. External disabled-mode and Kubernetes runtime
evidence is still required, so release state is **READY FOR TEST**.
