# LLM-01 — Reproducible build and OpenRouter routing update

## Deliverable

```text
Deliverable ID: LLM-01
Track: LiteLLM
Name: Reproducible image and requested OpenRouter routing configuration
Capability added: Stable image startup plus load-balanced/fallback OpenRouter aliases and Redis exact caching
Current state: Implemented and locally exercised
Target state: Release candidate deployable by final registry digest in Docker or Kubernetes
Feature flag: Added subsequently by LLM-02; this deliverable originally had only per-request no-store
Dependencies: GHCR, OpenRouter, PostgreSQL, shared Redis
```

## Scope

In scope: LiteLLM 1.93.1 digest pin, shared entrypoint, four requested models, direct aliases, `chat-free` load
balancing, bounded retries/timeouts/cooldowns, ordered fallback, Redis routing/auth/response caching, tests, and README.

Out of scope: Kubernetes manifests, semantic cache, Langfuse, guardrails, evaluation, MCP, provider data-policy
approval, multi-pod load testing, and production release.

## Configuration and behavior

- `chat-free` uses `simple-shuffle` across Nemotron 3 Super, North Mini Code, Gemma 4 26B A4B, and GPT-OSS 20B.
- Direct aliases expose each family. Ordered fallback ends at `openrouter-free`.
- Provider attempts have a 90-second timeout, two retries, failure threshold two, and 30-second cooldown.
- Redis stores exact completion cache entries for 600 seconds under `litellm:response-cache`, virtual-key auth cache
  entries for 300 seconds, and shared routing state.
- Prompts and responses can enter Redis when caching applies. Clients can send `cache: {"no-store": true}`.

## Evidence

```text
Compose config: passed
Pinned image build: passed
Embedded LiteLLM package: 1.93.1
Image entrypoint/default/custom/invalid worker contract: passed
Embedded YAML/model/routing/cache assertions: passed
Liveness and authenticated model list: passed
Redis /cache/ping: healthy, PING and cache set succeeded
Live request: HTTP 200; GPT-OSS direct alias fell back to North Mini Code
Repeated identical request: HTTP 200 with x-litellm-cache-key
```

Security: no new committed secrets; Redis password is copied only between ignored mode-600 runtime files. Exact cache
data is sensitive and Redis remains loopback/private-network accessible. OpenRouter receives request content according
to its provider policies.

Rollback: deploy the previously recorded final image digest. For local rollback, retag/redeploy the prior image with
`docker compose ... up -d --no-build`; do not delete PostgreSQL or Redis volumes.

Known limitations: Redis feature controls are now supplied by LLM-02; free-tier reliability is external; load
distribution, Redis outage behavior, streaming cache behavior, and
multi-replica coordination still need dedicated tests.

Status: **READY FOR TEST**

Recommended next deliverable: LLM-02 modular configuration and explicit global feature flags, without changing the
verified model aliases.
