# Local LiteLLM gateway

Production-oriented Docker Compose deployment of LiteLLM using OpenRouter free models, with an optional commented configuration for future local Ollama use.

## Layout

```text
litellm-local/
├── docker-compose.yml     # LiteLLM only; PostgreSQL is an external service
├── config.yaml            # models, routing, load balancing, fallback
├── .env.example           # secrets, image, host endpoints, model IDs
├── .gitignore
└── scripts/
    └── create-key.ps1     # budgeted and rate-limited client key
```

No Dockerfile is needed: the official LiteLLM image accepts the config directly. PostgreSQL is provided separately by `../langfuse/postgres`; LiteLLM does not start or own a database container. PostgreSQL persists keys, spend, budgets, and rate-limit metadata.

## What is configured

- `chat-free` load-balances across two currently free OpenRouter Gemma deployments using `simple-shuffle`.
- Direct `gemma-26b-free` and `gemma-31b-free` aliases are available for deterministic selection.
- Failed Gemma requests fall back to `openrouter-free`, which selects from OpenRouter's current free pool.
- Virtual keys enforce client `rpm_limit`, `tpm_limit`, and a recurring budget. `scripts/create-key.ps1` creates a 30 RPM, 30,000 TPM, $10/30-day key by default.
- Explicit nominal token prices make spend/budget accounting work for otherwise unpriced local models. Adjust them to represent electricity, hardware depreciation, or an internal chargeback rate.
- Container and dependency health checks, restarts, an init process, PostgreSQL persistence, and no-new-privileges are enabled.

## 1. Configure OpenRouter

Create an API key at [OpenRouter Keys](https://openrouter.ai/settings/keys) and set it in `.env`:

```dotenv
OPENROUTER_API_KEY=sk-or-v1-your-real-key
```

Free model availability and provider rate limits can change. The active identifiers were checked against OpenRouter's live model catalog on 2026-07-29. At that time Gemma had free variants, while DeepSeek and Llama did not. The config explains how to add verified free variants when they become available.

### Optional future Ollama

When Ollama is available, pull the model and make it reachable from Docker:

```powershell
ollama pull gemma3:4b-it-q4_K_M
curl.exe http://localhost:11434/api/tags
```

Set `OLLAMA_HOST=0.0.0.0:11434` for the Ollama service, then uncomment the Ollama variables in `.env` and the complete `gemma-local` deployment block in `config.yaml`.

Security note: binding to `0.0.0.0` can expose model servers to the LAN. Restrict ports 11434 and 8080 with the host firewall; only Docker/localhost should be allowed.

### Docker Desktop and Linux host addressing

The default `host.docker.internal` works natively in Docker Desktop. Compose's `extra_hosts: host-gateway` mapping supplies the same name on modern Docker Engine for Linux. If the model servers run on another machine, replace the bases with that machine's reachable LAN/DNS address. If LiteLLM and the model servers later share one Compose network, use service DNS names such as `http://ollama:11434` instead.

Do not use `localhost` in `config.yaml`: inside the LiteLLM container it means the LiteLLM container itself.

## 2. Prepare the external PostgreSQL database

Start the standalone PostgreSQL service first from `../langfuse/postgres`. LiteLLM should have a dedicated database and login role in that PostgreSQL instance—do not place LiteLLM tables in Langfuse's application database.

For an already-running PostgreSQL container, an administrator can create them once (replace the password):

```sql
CREATE ROLE litellm WITH LOGIN PASSWORD 'replace-with-a-strong-password';
CREATE DATABASE litellm OWNER litellm;
```

Set `DATABASE_URL` in LiteLLM's `.env` to the matching credentials and the host-published PostgreSQL port, for example:

```dotenv
DATABASE_URL=postgresql://litellm:URL_ENCODED_PASSWORD@host.docker.internal:5432/litellm
```

If `LANGFUSE_VM_PG_PORT` is not `5432`, use its value in this URL. `host.docker.internal` works on Docker Desktop, and this Compose file adds the Linux `host-gateway` mapping. The LiteLLM stack cannot use Compose `depends_on` for a container owned by another Compose project, so start PostgreSQL and confirm its health before LiteLLM.

## 3. Configure and start LiteLLM

```powershell
Copy-Item .env.example .env
# Edit .env and replace both change-me secrets; verify model names and ports.
docker compose pull
docker compose config
docker compose up -d
docker compose ps
docker compose logs -f litellm
```

Use a long random `LITELLM_MASTER_KEY` beginning with `sk-`. For a controlled deployment, replace the mutable image tag in `.env` with a tested version or digest before rollout.

Health endpoints:

```powershell
curl.exe http://localhost:4000/health/liveliness
curl.exe -H "Authorization: Bearer YOUR_MASTER_KEY" http://localhost:4000/health/readiness
```

## 4. Create a client key with limits

The master key is administrative; applications should use virtual keys. On Linux/WSL:

```bash
chmod +x scripts/create-key.sh
./scripts/create-key.sh
```

On Windows PowerShell:

```powershell
.\scripts\create-key.ps1
```

The JSON response contains `key`. Store it in a secret manager. The default key has a $10/30-day nominal budget, 30 RPM, 30,000 TPM, and at most five parallel requests. Override PowerShell defaults if needed:

```powershell
.\scripts\create-key.ps1 -MonthlyBudget 25 -RpmLimit 60 -TpmLimit 60000
```

Or override Linux/WSL defaults:

```bash
MONTHLY_BUDGET=25 RPM_LIMIT=60 TPM_LIMIT=60000 MAX_PARALLEL_REQUESTS=10 ./scripts/create-key.sh
```

Budget values are currency-denominated spend derived from the nominal costs in `config.yaml`. `30d` resets on the first day of each month at 00:00 UTC.

## 5. Test requests

Replace `YOUR_CLIENT_KEY` with the generated virtual key.

Load-balanced free route:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"chat-free","messages":[{"role":"user","content":"Reply with the model family you are."}],"max_tokens":50}'
```

Specific Gemma route with automatic free-router fallback:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"gemma-31b-free","messages":[{"role":"user","content":"Say hello in one sentence."}],"max_tokens":50}'
```

OpenRouter free-pool route:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"openrouter-free","messages":[{"role":"user","content":"Return only: OK"}],"max_tokens":10}'
```

Free endpoints are intended for development and low-volume use; availability, latency, and limits are controlled by OpenRouter and its upstream providers.

### Test production controls locally

All tests can be run from the Docker host against `localhost:4000`. They exercise the real LiteLLM proxy and PostgreSQL state; model calls also require a valid OpenRouter key and internet access.

Create a deliberately small test key and copy the returned `key` value:

```bash
MONTHLY_BUDGET=0.000001 RPM_LIMIT=2 TPM_LIMIT=100 MAX_PARALLEL_REQUESTS=1 ./scripts/create-key.sh
export TEST_KEY='sk-your-generated-test-key'
```

Make a request:

```bash
curl --fail-with-body http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $TEST_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"model":"chat-free","messages":[{"role":"user","content":"Reply with one short sentence."}],"max_tokens":20}'
```

- **Load balancing:** repeat the call and inspect LiteLLM logs/response metadata; `chat-free` has two deployments eligible for selection.
- **RPM limiting:** send three requests within one minute. With `RPM_LIMIT=2`, the third should return HTTP 429.
- **Budgeting:** the nominal model prices are $0.10/M input tokens and $0.20/M output tokens. The tiny test budget should be exhausted quickly; a later request should be rejected. Spend logging can be asynchronous, so allow a short delay before the follow-up request.
- **Concurrency:** run two slow requests simultaneously. With `MAX_PARALLEL_REQUESTS=1`, one should be rejected while the other is active.
- **Fallback:** fallback happens only after eligible failures/retries. Free-provider availability is external, so do not deliberately corrupt production configuration merely to test it on a shared instance.

Delete or revoke the temporary test key after testing through the LiteLLM Admin UI/API.

## Operations

```powershell
docker compose restart litellm
docker compose logs --tail 200 litellm
docker compose down
```

`docker compose down` stops only LiteLLM. It does not stop or delete the separately managed PostgreSQL service or its data.

For horizontal LiteLLM replicas, add Redis and configure shared router state before scaling; this project intentionally runs one gateway service with multiple workers. Place TLS/reverse-proxy authentication in front of port 4000 for any non-local exposure, restrict the Admin UI, back up the PostgreSQL volume, and monitor health, error rate, latency, and budget rejection responses.

Redis is intentionally deferred in the current single-container deployment. Before adding a second LiteLLM container or host, follow the complete [future Redis scaling guide](docs/REDIS_SCALING.md) for architecture, configuration, security, rollout, and validation.

## Official syntax references

- [Config file, model aliases, environment values, load balancing, and fallbacks](https://docs.litellm.ai/docs/proxy/configs)
- [Routing and load balancing](https://docs.litellm.ai/docs/proxy/load_balancing)
- [Fallbacks and retry behavior](https://docs.litellm.ai/docs/proxy/reliability)
- [Virtual-key budgets and rate limits](https://docs.litellm.ai/docs/proxy/users)
- [Ollama provider](https://docs.litellm.ai/docs/providers/ollama)
- [OpenAI-compatible endpoints (llama.cpp)](https://docs.litellm.ai/docs/providers/openai_compatible)
