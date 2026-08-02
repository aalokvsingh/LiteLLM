# LLM-00 — Current-state assessment

## Deliverable

```text
Deliverable ID: LLM-00
Track: LiteLLM
Name: Current-state assessment
Capability added: Verified baseline and prioritized release risks
Current state: Gateway configuration exists without delivery records or reproducible runtime evidence
Target state: Current capabilities, dependencies, versions, risks, and next deliverable are recorded
Feature flag: Not applicable; assessment only
Dependencies: Docker Compose, PostgreSQL, Ollama, llama.cpp
```

## Assessment basis

Assessed on 2026-07-29 from commit `33b1649` on branch `litellm`. The repository path required by `AGENTS.md`,
`docs/prompts/litellm-modular-platform-delivery-playbook.md`, is absent. The applicable LLM-00 requirements were
therefore read from the tracked authoritative source, `docs/litellm-platform-delivery-master-prompt.md`.

Files inspected:

- `AGENTS.md`, `CLAUDE.md`, root `README.md`, build and architecture documentation.
- `services/litellm/docker-compose.yml`, `config.yaml`, `.env.example`, `.gitignore`, `README.md`, and
  `scripts/create-key.ps1`.
- The duplicate `config.yml`, timestamped backup directory, Git history, tracked-file list, file modes, and the
  names (not values) of variables in the ignored local `.env`.

No nested `AGENTS.md`, Dockerfile, dependency lock, automated test, CI workflow, Makefile, configuration renderer,
or LiteLLM-specific release record exists.

## Capability delta

| Area | Before | After |
| --- | --- | --- |
| User capability | Existing gateway behavior was undocumented as delivery evidence | Existing routes and governance helpers are mapped |
| Operator capability | No release baseline | Version, dependency, health, rollback, and evidence gaps are recorded |
| Security | Controls and gaps were mixed in the service README | Secret, exposure, image, and tenant risks are explicit |
| Reliability | Retries, cooldown, fallback, and health checks existed | Their configured state and untested status are distinguished |
| Observability | Health checks and spend logs only | Missing metrics, tracing, and structured evidence are recorded |
| Configuration | One active config plus stale duplicate files | Active file and configuration ambiguity are identified |
| Dependencies | Dependencies were implicit | PostgreSQL, Ollama, llama.cpp, image, and host networking are inventoried |

## Current architecture and behavior

The active Compose project contains a LiteLLM proxy and PostgreSQL 16. PostgreSQL is private to the Compose network
and persists its data in `postgres_data`. LiteLLM reaches host-managed Ollama and llama.cpp endpoints through
`host.docker.internal`.

`config.yaml` defines:

- `local-balanced`: two deployments selected with `simple-shuffle`, with declared 30/20 RPM and 30,000/20,000 TPM
  capacities.
- `gemma-local`: Ollama-backed Gemma route.
- `deepseek-local`: OpenAI-compatible llama.cpp DeepSeek route.
- Gemma-to-DeepSeek fallback, two retries, 120-second router/request timeouts, failure cooldown, nominal token costs,
  master-key authentication, PostgreSQL persistence, and spend logs.
- A PowerShell helper that creates model-restricted virtual keys with RPM, TPM, and recurring budget limits.

These are configuration findings, not runtime proof. No container, provider call, failure injection, rate-limit test,
budget test, migration test, or restart/recovery test was executed during LLM-00.

## Version and dependency inventory

| Component | Declared version | Assessment |
| --- | --- | --- |
| LiteLLM | `docker.litellm.ai/berriai/litellm:main-latest` by default | Mutable and unreproducible; exact LiteLLM version unknown |
| PostgreSQL | `postgres:16-alpine` | Major pinned only; Alpine patch and digest mutable |
| Docker Compose | v2 syntax required | Local CLI/runtime unavailable from this WSL environment |
| Ollama | External host service; no version pin | Version and model artifact provenance unknown |
| Gemma | `gemma3:4b-it-q4_K_M` example | Operator-overridable; artifact digest unknown |
| llama.cpp | External host service; no version pin | Version unknown |
| DeepSeek | `openai/deepseek` example | GGUF path, quantization, and artifact digest unknown |
| Python dependencies | Supplied by mutable LiteLLM image | No lock or software bill of materials |

## Capability map

| Capability | State | Evidence and qualification |
| --- | --- | --- |
| Compose gateway and PostgreSQL | PARTIAL | Defined with health checks and persistence; Compose/runtime validation unavailable |
| Model aliases and routing | PARTIAL | Three public aliases are configured; no provider response evidence |
| Load balancing | PARTIAL | `simple-shuffle` and capacity metadata configured; distribution not tested |
| Gemma-to-DeepSeek fallback | PARTIAL | Fallback configured; provider-call count and outage behavior not tested |
| Retries, timeouts, cooldown | PARTIAL | Bounded values configured; failure classifications not verified |
| Master-key authentication | PARTIAL | Environment-backed key configured; negative and rotation tests absent |
| PostgreSQL control plane | PARTIAL | Database URL and persistence configured; migration/backup/restore evidence absent |
| Virtual keys | MANUAL | Creation script exists; generation, expiry, revocation, and isolation untested |
| Per-key rate limits | MANUAL | Script submits RPM/TPM limits; rejection behavior untested |
| Per-key budgets | MANUAL | Script submits a recurring budget; accounting/rejection behavior untested |
| Liveness/readiness | PARTIAL | Liveness healthcheck and documented readiness route; dependency semantics unverified |
| Metrics and tracing | ABSENT | No Prometheus or Langfuse integration in this service |
| Redis coordination/cache | ABSENT | README correctly states Redis is required before horizontal scaling |
| Guardrails/evaluation events | ABSENT | No integration in this service; other services were not assessed or modified |
| Modular feature controls | ABSENT | No `FEATURE_*` controls or configuration rendering mechanism |
| Automated tests and CI | ABSENT | No service tests or workflows found |
| Reproducible build | ABSENT | Mutable image and no build/lock/metadata strategy |

No capability is marked `WORKING AND TESTED`; runtime evidence is absent.

## Security and privacy review

```text
Secrets introduced: None
Data exported: Prompts/responses and metadata are sent to the selected host model server during normal use
Prompts exported: Yes, to Ollama or llama.cpp when requests run
Responses exported: Returned through LiteLLM; spend records are persisted in PostgreSQL
User identifiers exported: Not established; no metadata allowlist is configured
Tenant isolation impact: Virtual-key model limits exist, but team/user isolation is not evidenced
Fail-open or fail-closed behavior: Provider routing fails over Gemma to DeepSeek; no optional integration policy exists
```

Positive controls include ignored `.env`, placeholder-only `.env.example`, no published PostgreSQL port,
`no-new-privileges`, read-only config mounting, bounded request retries, and health checks. Gaps include a mutable
gateway image, gateway port binding on all host interfaces by default, no TLS/reverse proxy, no admin network
boundary, no secret-strength startup validation, no image signature/SBOM evidence, and no automated secret scan.

The ignored `.env` contains the expected variable names and was not inspected for values or added to documentation.

## Configuration and file findings

- `docker-compose.yml` mounts only `config.yaml`; `config.yml` is not active and starts with invalid non-YAML text.
- `backup-before-codex-20260727-165030/` is tracked source backup material, creating configuration ambiguity.
- Several text files are executable (`755`) without an operational need.
- Compose provides defaults for non-secret settings and requires the two secrets through `.env`.
- `env_file: .env` makes the ignored local file mandatory even though most provider variables are represented in
  `.env.example`.
- The documented claim that capacity metadata produces an exact 60/40 selection should be validated against the
  pinned LiteLLM version before it is treated as guaranteed behavior.
- The README's statement that a `30d` budget resets on the first calendar day needs version-specific verification.

## Tests and evidence

```text
Passed: Repository inspection, tracked-file inventory, Git baseline review, local .env variable-name comparison
Failed: None
Skipped: Runtime, provider, database, fallback, rate-limit, budget, restart, and security tests (assessment scope)
Not available: Docker Compose validation; Docker Desktop is not integrated with this WSL distribution
```

## Rollback

LLM-00 changes documentation only. Roll back by reverting the four LLM-00 documentation files; no service restart,
database action, image change, or feature toggle is required.

## Acceptance and release state

- [x] Repository, active LiteLLM files, history, dependencies, versions, and current diff inspected.
- [x] Existing, partial, manual, and absent capabilities distinguished without changing production behavior.
- [x] Feature and risk registers created.
- [x] Security, reliability, test, operational, and evidence gaps recorded.
- [ ] Docker Compose configuration validated in an environment with Docker Compose v2.
- [ ] Runtime claims verified against pinned LiteLLM and provider versions.

Status: **READY FOR TEST**

## Recommended next deliverable

Proceed with **LLM-01 — Reproducible LiteLLM build** only after Compose validation is available. Pin a tested
LiteLLM image by immutable digest/version, record embedded package metadata, define rollback image selection, add a
build/config smoke test, and avoid changing routing behavior. Cleanup of stale tracked configuration should be a
separately approved corrective change or an explicit part of LLM-01 scope.
