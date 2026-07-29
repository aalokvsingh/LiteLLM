# Future Redis scaling guide

This document describes how to add Redis when the LiteLLM gateway is scaled beyond the current single-container deployment. Redis is **not enabled now** and is not required to start the present service.

## Current architecture

```text
Clients
   |
   v
One LiteLLM container (one or more worker processes)
   |-- PostgreSQL: keys, users, spend, budgets, history
   `-- OpenRouter: model inference
```

PostgreSQL is the durable data store. `fail_closed_budget_enforcement: true` makes PostgreSQL authoritative when LiteLLM cannot safely verify a budget.

## When to add Redis

Add Redis before any of the following changes:

- running two or more LiteLLM containers;
- deploying LiteLLM across multiple hosts or Kubernetes replicas;
- placing a load balancer in front of multiple LiteLLM replicas;
- requiring strict shared RPM, TPM, or parallel-request enforcement at higher traffic;
- requiring shared deployment usage, cooldown, and health state across replicas;
- performing rolling deployments where old and new replicas serve traffic together.

Multiple worker processes in one container are not the same as multiple containers. Redis is most important once requests can reach independent LiteLLM replicas.

## Why shared counters matter

Without shared state, two replicas can each believe that a key has unused capacity. A key limited to 30 RPM could receive approximately 30 requests through each replica. Redis provides a combined counter, so all replicas enforce the same total.

Redis can coordinate:

- requests and tokens used in the current rate-limit window;
- active parallel requests;
- deployment capacity used by routing decisions;
- recent failures and deployment cooldowns;
- hot-path budget counters between persistent database reconciliation.

Redis complements PostgreSQL; it does not replace it.

| PostgreSQL | Redis |
|---|---|
| Persistent keys and users | Fast shared counters |
| Spend and budget records | Current RPM/TPM windows |
| Historical usage | Active request counts |
| Durable configuration state | Shared router/cooldown state |

## Target architecture

```text
Clients
   |
   v
TLS reverse proxy / load balancer
   |-------------------|
   v                   v
LiteLLM replica 1   LiteLLM replica 2
   |                   |
   |------ Redis -------|  shared runtime counters
   |                   |
   `---- PostgreSQL ----'  durable keys, spend, budgets
             |
             v
         OpenRouter
```

## Recommended deployment approach

Run Redis as a separately managed backing service, similar to PostgreSQL. Do not embed Redis in the LiteLLM Compose project if it will be shared by multiple hosts or independently maintained services.

For production:

- pin a tested Redis version;
- use authentication and TLS when traffic crosses a host boundary;
- expose Redis only to trusted application hosts, never to the public internet;
- configure persistence according to the acceptable counter-loss window;
- configure memory limits and an eviction policy appropriate for LiteLLM;
- monitor memory, rejected connections, evictions, latency, and restarts;
- use a managed Redis or a high-availability Redis topology when gateway availability requires it.

## Future environment variables

Add these to `.env` only when Redis is deployed:

```dotenv
REDIS_HOST=redis.internal.example
REDIS_PORT=6379
REDIS_PASSWORD=replace-with-a-secret
```

If TLS is required, use the Redis URL/settings supported by the pinned LiteLLM version and validate its certificate behavior before production rollout. Do not commit credentials.

## Future LiteLLM configuration

Add the Redis connection and strict deployment-limit check under the existing `router_settings` section:

```yaml
router_settings:
  routing_strategy: simple-shuffle
  num_retries: 2
  timeout: 120
  allowed_fails: 2
  cooldown_time: 30

  # Future multi-replica shared state:
  redis_host: os.environ/REDIS_HOST
  redis_port: os.environ/REDIS_PORT
  redis_password: os.environ/REDIS_PASSWORD
  optional_pre_call_checks:
    - enforce_model_rate_limits
```

The existing virtual-key limits (`rpm_limit`, `tpm_limit`, and `max_parallel_requests`) remain on keys or teams. Redis makes their live enforcement consistent across replicas.

Keep the existing budget safety setting:

```yaml
general_settings:
  fail_closed_budget_enforcement: true
```

Before implementing, verify these fields against the documentation for the exact LiteLLM image version being deployed. Avoid combining an unpinned `main-latest` image with an untested infrastructure change.

## Rollout sequence

1. Pin and back up the current LiteLLM configuration.
2. Deploy Redis on a private network and verify authentication/connectivity from the LiteLLM host.
3. Add Redis variables to the secret-managed environment.
4. Add Redis settings to `router_settings`.
5. Restart one LiteLLM replica and inspect startup logs.
6. Exercise keys with low test RPM, TPM, and concurrency limits.
7. Add a second LiteLLM replica behind the load balancer.
8. Confirm combined limits are enforced across both replicas.
9. Perform a controlled replica restart and verify continued service.
10. Add monitoring and alerts before increasing traffic.

## Validation plan

Create a temporary key with deliberately low limits:

```bash
RPM_LIMIT=2 \
TPM_LIMIT=100 \
MAX_PARALLEL_REQUESTS=1 \
MONTHLY_BUDGET=0.000001 \
./scripts/create-key.sh
```

Then:

1. Send alternating requests through both LiteLLM replicas.
2. Verify the combined third request in one minute receives HTTP 429, rather than each replica allowing two requests.
3. Run two requests concurrently and verify the shared maximum of one.
4. Confirm both replicas observe a deployment cooldown after an eligible upstream failure.
5. Verify budget rejection using the nominal token prices.
6. Restart Redis during a controlled test and confirm the documented failure behavior.
7. Confirm PostgreSQL spend records remain intact after Redis restarts.

Do not run failure-injection tests against a shared production environment.

## Operational cautions

- Redis loss must not delete PostgreSQL keys or historical spend; PostgreSQL remains durable storage.
- A Redis restart can temporarily affect hot counters depending on persistence and LiteLLM behavior.
- Keep `fail_closed_budget_enforcement: true` when exceeding a budget would be unacceptable.
- Size PostgreSQL and Redis connections for the number of LiteLLM workers multiplied by the number of replicas.
- A second container alone does not provide high availability if both replicas, Redis, and PostgreSQL reside on one failed host.
- Use health checks at both the container and load-balancer layers.
- Restrict the LiteLLM master key to administration; clients should use virtual keys.

## Official references

- [LiteLLM load balancing and multi-instance Redis state](https://docs.litellm.ai/docs/proxy/load_balancing)
- [LiteLLM budgets and rate limits](https://docs.litellm.ai/docs/proxy/users)

