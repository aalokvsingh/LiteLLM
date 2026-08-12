# LiteLLM service template

Production-oriented template for this reusable workflow:

```text
build once -> run locally -> test -> push exact image -> run on a VM
```

The image contains the LiteLLM runtime and versioned, non-secret `config.yaml`. Environment-specific values and secrets are supplied only when the container starts.

## Structure

```text
services/litellm/
|-- Dockerfile
|-- .dockerignore
|-- compose.yaml
|-- config.yaml
|-- build.env.example
|-- runtime/
|   |-- nonsecret.env.example
|   `-- secrets.env.example
`-- scripts/
    |-- init-local.sh
    |-- build.sh
    |-- verify-image.sh
    |-- validate-config.sh
    |-- configure-redis.sh
    |-- run.sh
    |-- smoke-test.sh
    |-- create-key.sh
    |-- push.sh
    `-- export-image.sh
```

## Configuration boundary

| File | Purpose | Future mapping |
|---|---|---|
| `build.env` | Image repository, tag, base image | CI/CD variables |
| `runtime/nonsecret.env` | Port, workers, environment | ConfigMap |
| `runtime/secrets.env` | Master key, provider key, database URL | Secret/external secret manager |
| `config.yaml` | Versioned LiteLLM routing and controls | Baked into tested image |

This boundary means Kubernetes can be added later without changing the Dockerfile, image, or application configuration.

### Build image versus runtime configuration

The Dockerfile creates one reusable application image:

```text
official LiteLLM 1.93.1 image (immutable digest)
  + config.yaml
  + docker-entrypoint.sh
  = litellm-service:<platform-version>
```

`LITELLM_BASE_IMAGE`, `LITELLM_VERSION`, and `IMAGE_VERSION` are build arguments. They select and label image
contents; they are not application runtime variables. Compose retains a `build` section for convenient local builds,
but `./scripts/run.sh` uses `--no-build`. Kubernetes should pull the already-built final image by registry digest and
inject only runtime configuration.

`docker-entrypoint.sh` is the common Docker, Compose, and Kubernetes startup contract. It validates
`LITELLM_WORKERS`, adds `--num_workers`, and delegates to LiteLLM's upstream production entrypoint. Compose does not
repeat the application command.

## Models, routing, and reliability

| Public alias | Behavior | OpenRouter model |
|---|---|---|
| `chat-free` | Load-balanced group | All four models below |
| `nemotron-free` | Direct family alias | `nvidia/nemotron-3-super-120b-a12b:free` |
| `north-code-free` | Direct coding alias | `cohere/north-mini-code:free` |
| `gemma-free` | Direct Gemma alias | `google/gemma-4-26b-a4b-it:free` |
| `gpt-oss-free` | Direct OpenAI open-weight alias | `openai/gpt-oss-20b:free` |
| `openrouter-free` | Last-resort internal fallback | OpenRouter's current free pool |

Repeating `model_name: chat-free` four times creates one LiteLLM model group. `simple-shuffle` randomly selects an
available deployment. Requests retry at most twice inside the group; repeatedly failing deployments cool down for 30
seconds; then LiteLLM evaluates the alias-specific ordered fallback list. The bounded chain returns an error when
exhausted.

Free endpoints are not an availability guarantee. OpenRouter can change quotas, availability, identifiers, retention
policies, or pricing. Nominal costs in `config.yaml` are internal chargeback values used to keep budgets meaningful,
not claims about OpenRouter billing.

## Redis caching and shared state

Redis integration is controlled independently at container startup. The example values are disabled, while an
operator can enable only the capabilities a deployment needs:

| Platform flag | Enabled behavior |
|---|---|
| `FEATURE_REDIS_ROUTING_ENABLED` | Shares router cooldown and coordination state between workers or pods. |
| `FEATURE_RESPONSE_CACHE_ENABLED` | Stores exact chat/completion responses for 600 seconds. |
| `FEATURE_REDIS_AUTH_CACHE_ENABLED` | Shares virtual-key authentication cache entries for 300 seconds. |

When all three flags are `false`, the rendered LiteLLM configuration contains no Redis host, password, or cache
client configuration. Redis credentials are not required and LiteLLM does not initialize Redis. When any flag is
`true`, startup requires `REDIS_HOST`, `REDIS_PORT`, and `REDIS_PASSWORD`; an invalid flag, missing setting, or invalid
port stops startup with configuration exit status 78. Flags are rendered once at startup, so changing one requires a
container restart.

LiteLLM connects to the standalone `services/redis` service using `redis:6379` on `litellm-platform`. After
initializing Redis and deliberately enabling the desired flags in `runtime/nonsecret.env`, run:

```bash
./scripts/configure-redis.sh
```

The current local profile enables all three uses:

- Exact response caching for chat/completion calls under `litellm:response-cache`, with a 600-second TTL.
- Shared virtual-key authentication caching with a 300-second TTL.
- Shared router/rate state across workers and future pods.

Exact caching stores request-derived keys and responses in Redis. Sensitive or non-repeatable requests should send
`"cache": {"no-store": true}`. Semantic caching is not enabled because approximate matches can be unsafe for
multi-turn and agentic workloads. Redis is not the system of record; PostgreSQL remains the control-plane store.

Other applications should use separate key prefixes/database numbers. Logical Redis databases are not a security
boundary; use separate instances when independent credentials or hard isolation are required.

## 1. Initialize local files

```bash
cd /home/alok/LiteLLM-Platform/services/litellm
./scripts/init-local.sh
```

Edit `runtime/secrets.env` and replace every placeholder. It is Git-ignored and set to permission `600`.

The companion PostgreSQL service under `services/postgres` creates the shared `litellm-platform` Docker network. Start PostgreSQL first and use `postgres:5432` in `DATABASE_URL`.

Initialize and start `services/redis`, then run `./scripts/configure-redis.sh`. In Kubernetes, provide `REDIS_HOST`,
`REDIS_PORT`, and `REDIS_PASSWORD` from a ConfigMap and secret manager instead.

The default build uses stable LiteLLM `1.93.1`, pinned to its signed GHCR release digest. Upgrade
`LITELLM_VERSION` and `LITELLM_BASE_IMAGE` together only after validating the new release.

## 2. Build locally

```bash
./scripts/build.sh
./scripts/verify-image.sh
./scripts/validate-config.sh
```

Equivalent command:

```bash
docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  build --pull litellm
```

## 3. Run the exact image

```bash
./scripts/run.sh
```

The script uses `--no-build`, preventing an accidental rebuild:

```bash
docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  up -d --no-build litellm
```

## 4. Test locally

```bash
./scripts/smoke-test.sh

docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  logs -f litellm
```

Before approving a production release, execute and record the applicable cases in the
[LiteLLM production feature test plan](../../docs/runbooks/litellm-production-feature-test-plan.md). That runbook
contains positive, negative, dependency-failure, security, rollback, and evidence requirements for the capabilities
implemented so far.

Create an application key with budget, RPM, TPM, model access, and concurrency controls:

```bash
./scripts/create-key.sh
```

Applications should use virtual keys, never the master key.

Verify Redis cache health with the administrative master key:

```bash
master_key=$(sed -n 's/^LITELLM_MASTER_KEY=//p' runtime/secrets.env)
curl --fail --silent --show-error \
  -H "Authorization: Bearer $master_key" \
  http://127.0.0.1:4000/cache/ping
unset master_key
```

## 5. Push the tested image

Set the target repository and immutable tag in `build.env`:

```dotenv
IMAGE_REPOSITORY=registry.example.com/ai/litellm-service
IMAGE_TAG=git-abc123
```

Tag the already-tested local image if its current name differs, then push it:

```bash
docker tag litellm-service:local \
  registry.example.com/ai/litellm-service:git-abc123

./scripts/push.sh
```

Record the returned registry digest. Tagging and pushing do not rebuild the image.

## 6. Run the same image on a VM

Copy these files to the VM:

```text
compose.yaml
build.env
runtime/nonsecret.env
runtime/secrets.env
```

Use a securely created VM-specific `runtime/secrets.env`, then:

```bash
docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  pull litellm

docker compose \
  --env-file build.env \
  --env-file runtime/nonsecret.env \
  up -d --no-build litellm
```

The database URL must use a hostname reachable from the VM container.

For an offline VM:

```bash
./scripts/export-image.sh litellm-service:local litellm-service.tar.gz
# Copy the archive to the VM, then:
gzip -dc litellm-service.tar.gz | docker load
```

## 7. Future Kubernetes use

No Kubernetes manifests are included now. The current structure already maps cleanly:

| Current artifact | Future Kubernetes resource |
|---|---|
| Tested registry digest | Deployment container image |
| `runtime/nonsecret.env` | ConfigMap |
| `runtime/secrets.env` | Secret/external secret manager |
| Port `4000` | Service |
| Health endpoints | Startup, readiness, and liveness probes |

The baked `config.yaml` stays part of the tested image. Only infrastructure manifests need to be added later.

The image owns its startup contract. `docker-entrypoint.sh` validates `LITELLM_WORKERS` and delegates to LiteLLM's
upstream production entrypoint, so Docker Compose does not duplicate the image command. In Kubernetes:

- Set `LITELLM_WORKERS` through a ConfigMap-backed environment variable.
- Normally omit `command` and `args` so the tested image defaults are used.
- Kubernetes `args` replace the image `CMD` but still pass through the platform entrypoint.
- Kubernetes `command` replaces the image `ENTRYPOINT`; use it only when intentionally running another process.
- Send `SIGTERM` and allow at least the documented 30-second termination grace period.

Redis shared state is configured, but multi-replica behavior still requires Kubernetes load, dependency-outage, and
tenant-isolation tests before scaling beyond one replica.

For Kubernetes, put the three feature flags and non-secret Redis endpoint in a ConfigMap and the Redis password in a
Secret or external secret manager. Keep flags disabled in workloads that do not need Redis; the same tested image can
serve both configurations without changing its command or rebuilding it.

## 8. CI

The workflow is stored at:

```text
.github/workflows/litellm-build-image.yml
```

It uses a Linux self-hosted runner because a Docker Desktop or private-LAN registry is not reachable from a GitHub-hosted runner.

Required repository variables:

```text
IMAGE_REPOSITORY=localhost:5000/litellm-service
LITELLM_BASE_IMAGE=ghcr.io/berriai/litellm:v1.93.1@sha256:caee7ffd8ae5ff84d4d37610a1871367eb037d5349ace155b2f9fd9e44cb5e1f
```

The runner needs Docker and labels:

```text
self-hosted
linux
litellm-builder
```

CI builds a commit-tagged image, verifies the embedded config hash and secret exclusion, pushes the tested image, and reports its immutable digest.

## Official references

- [LiteLLM OpenRouter provider](https://docs.litellm.ai/docs/providers/openrouter)
- [LiteLLM load balancing](https://docs.litellm.ai/docs/proxy/load_balancing)
- [LiteLLM fallbacks, retries, timeouts, and cooldowns](https://docs.litellm.ai/docs/proxy/reliability)
- [LiteLLM Redis response caching](https://docs.litellm.ai/docs/proxy/caching)
- [OpenRouter free models](https://openrouter.ai/collections/free-models)

## Template rules for future services

1. Build code and versioned non-secret behavior into the image.
2. Never copy credentials or `.env` files into an image.
3. Build once and test that exact image.
4. Tag and push without rebuilding.
5. Deploy by immutable digest when possible.
6. Map runtime non-secrets to a ConfigMap.
7. Map runtime secrets to a Secret manager.
8. Keep environment differences outside the image.
9. Add health checks, resource limits, graceful termination, and rollback checks.
10. Pin base images and scan final images before promotion.
