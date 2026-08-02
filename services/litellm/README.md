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

## 1. Initialize local files

```bash
cd /home/alok/LiteLLM-Platform/services/litellm
./scripts/init-local.sh
```

Edit `runtime/secrets.env` and replace every placeholder. It is Git-ignored and set to permission `600`.

The companion PostgreSQL service under `services/postgres` creates the shared `litellm-platform` Docker network. Start PostgreSQL first and use `postgres:5432` in `DATABASE_URL`.

For reproducible builds, edit `build.env` and pin `LITELLM_BASE_IMAGE` to a tested digest instead of `main-latest`.

## 2. Build locally

```bash
./scripts/build.sh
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

Create an application key with budget, RPM, TPM, model access, and concurrency controls:

```bash
./scripts/create-key.sh
```

Applications should use virtual keys, never the master key.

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

Keep one replica until Redis shared counters are configured for consistent rate limits, budgets, concurrency, and routing across replicas.

## 8. CI

The workflow is stored at:

```text
.github/workflows/litellm-build-image.yml
```

It uses a Linux self-hosted runner because a Docker Desktop or private-LAN registry is not reachable from a GitHub-hosted runner.

Required repository variables:

```text
IMAGE_REPOSITORY=localhost:5000/litellm-service
LITELLM_BASE_IMAGE=docker.litellm.ai/berriai/litellm@sha256:TESTED_BASE_DIGEST
```

The runner needs Docker and labels:

```text
self-hosted
linux
litellm-builder
```

CI builds a commit-tagged image, verifies the embedded config hash and secret exclusion, pushes the tested image, and reports its immutable digest.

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
