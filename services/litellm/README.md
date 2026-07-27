# Local LiteLLM gateway

Production-oriented Docker Compose deployment of LiteLLM in front of an Ollama-hosted Gemma model and a llama.cpp-hosted DeepSeek model.

## Layout

```text
litellm-local/
├── docker-compose.yml     # LiteLLM and persistent PostgreSQL
├── config.yaml            # models, routing, load balancing, fallback
├── .env.example           # secrets, image, host endpoints, model IDs
├── .gitignore
└── scripts/
    └── create-key.ps1     # budgeted and rate-limited client key
```

No Dockerfile is needed: the official LiteLLM image accepts the config directly. PostgreSQL persists keys, spend, budgets, and rate-limit metadata. The database is not published to the host.

## What is configured

- `local-balanced` load-balances across Gemma and DeepSeek with `simple-shuffle`. The configured deployment `rpm`/`tpm` values weight selection 60/40 and represent upstream capacity—not client quotas.
- `gemma-local` routes directly to Ollama. After two retries, eligible failures fall back to `deepseek-local`.
- Virtual keys enforce client `rpm_limit`, `tpm_limit`, and a recurring budget. `scripts/create-key.ps1` creates a 30 RPM, 30,000 TPM, $10/30-day key by default.
- Explicit nominal token prices make spend/budget accounting work for otherwise unpriced local models. Adjust them to represent electricity, hardware depreciation, or an internal chargeback rate.
- Container and dependency health checks, restarts, an init process, PostgreSQL persistence, and no-new-privileges are enabled.

## 1. Prepare host model servers

Ollama must be listening on a non-loopback interface so Docker can reach it. For example, set `OLLAMA_HOST=0.0.0.0:11434`, restart Ollama, pull the exact model tag, then verify:

```powershell
ollama list
curl.exe http://localhost:11434/api/tags
```

Start llama.cpp's OpenAI-compatible server on all interfaces (the executable name varies by install):

```powershell
llama-server -m C:\models\deepseek.gguf --host 0.0.0.0 --port 8080 --alias deepseek
curl.exe http://localhost:8080/v1/models
```

Set `OLLAMA_MODEL` and `LLAMACPP_MODEL` in `.env` to the exact identifiers returned by those services, retaining the respective `ollama_chat/` and `openai/` LiteLLM provider prefixes shown in `.env.example`. Keep `/v1` at the end of `LLAMACPP_API_BASE`.

Security note: binding to `0.0.0.0` can expose model servers to the LAN. Restrict ports 11434 and 8080 with the host firewall; only Docker/localhost should be allowed.

### Docker Desktop and Linux host addressing

The default `host.docker.internal` works natively in Docker Desktop. Compose's `extra_hosts: host-gateway` mapping supplies the same name on modern Docker Engine for Linux. If the model servers run on another machine, replace the bases with that machine's reachable LAN/DNS address. If LiteLLM and the model servers later share one Compose network, use service DNS names such as `http://ollama:11434` instead.

Do not use `localhost` in `config.yaml`: inside the LiteLLM container it means the LiteLLM container itself.

## 2. Configure and start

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

## 3. Create a client key with limits

The master key is administrative; applications should use virtual keys:

```powershell
.\scripts\create-key.ps1
```

The JSON response contains `key`. Store it in a secret manager. Override defaults if needed:

```powershell
.\scripts\create-key.ps1 -MonthlyBudget 25 -RpmLimit 60 -TpmLimit 60000
```

Budget values are currency-denominated spend derived from the nominal costs in `config.yaml`. `30d` resets on the first day of each month at 00:00 UTC.

## 4. Test requests

Replace `YOUR_CLIENT_KEY` with the generated virtual key.

Load-balanced route:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"local-balanced","messages":[{"role":"user","content":"Reply with the model family you are."}],"max_tokens":50}'
```

Gemma route with automatic DeepSeek fallback:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"gemma-local","messages":[{"role":"user","content":"Say hello in one sentence."}],"max_tokens":50}'
```

Direct DeepSeek route:

```powershell
curl.exe http://localhost:4000/v1/chat/completions -H "Authorization: Bearer YOUR_CLIENT_KEY" -H "Content-Type: application/json" -d '{"model":"deepseek-local","messages":[{"role":"user","content":"Return only: OK"}],"max_tokens":10}'
```

To exercise fallback, temporarily stop Ollama, call `gemma-local`, and restart Ollama. Do not do this on a shared production host.

## Operations

```powershell
docker compose restart litellm
docker compose logs --tail 200 litellm
docker compose down
```

`docker compose down` retains the named PostgreSQL volume. `docker compose down -v` deletes keys and spend history and should only be used when that data loss is intended.

For horizontal LiteLLM replicas, add Redis and configure shared router state before scaling; this project intentionally runs one gateway service with multiple workers. Place TLS/reverse-proxy authentication in front of port 4000 for any non-local exposure, restrict the Admin UI, back up the PostgreSQL volume, and monitor health, error rate, latency, and budget rejection responses.

## Official syntax references

- [Config file, model aliases, environment values, load balancing, and fallbacks](https://docs.litellm.ai/docs/proxy/configs)
- [Routing and load balancing](https://docs.litellm.ai/docs/proxy/load_balancing)
- [Fallbacks and retry behavior](https://docs.litellm.ai/docs/proxy/reliability)
- [Virtual-key budgets and rate limits](https://docs.litellm.ai/docs/proxy/users)
- [Ollama provider](https://docs.litellm.ai/docs/providers/ollama)
- [OpenAI-compatible endpoints (llama.cpp)](https://docs.litellm.ai/docs/providers/openai_compatible)
