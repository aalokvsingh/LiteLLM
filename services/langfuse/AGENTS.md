# AGENTS.md — Langfuse platform

These instructions apply to every file under `services/langfuse` and supplement the repository-level `AGENTS.md`.

## Mission

Build a self-hosted, production-grade Langfuse observability platform for LiteLLM, with local Docker validation and a
deployment path to private Azure Kubernetes Service (AKS). Langfuse must remain an optional, fail-open observability
dependency. A Langfuse failure must never repeat or fail an otherwise successful LLM provider request.

## Folder boundary

Keep all Langfuse-owned planning, decisions, deployment configuration, integration contracts, tests, runbooks,
release evidence, and the final portability prompt inside `services/langfuse`.

Persistent dependencies are independently owned services and must not be implemented inside this folder:

- PostgreSQL for transactional Langfuse data.
- ClickHouse for observations, traces, and scores.
- Redis or Valkey for queues and cache.
- S3-compatible object storage for ingestion events and media.

Narrow changes to `services/litellm` are allowed only in a dedicated integration deliverable after the integration
contract is documented here. Do not modify unrelated services.

## Mandatory workflow

For every deliverable:

1. Read this file, `SKILL.md`, the relevant folder-local decisions, the current feature/risk registers, and official
   documentation for the versions in scope.
2. Inspect the relevant files, tests, dependency contracts, and Git diff before editing.
3. Explain the capability, current/target state, files, dependencies, risks, rollback, and exclusions to the user.
4. Obtain user understanding/approval before implementation when the work changes architecture or runtime behavior.
5. Implement one independently releasable deliverable only.
6. Validate enabled, disabled, missing-configuration, dependency-unavailable, restart, and rollback behavior as
   applicable.
7. Validate Docker Compose and rendered Kubernetes/Helm output when those artifacts exist.
8. Review the complete diff for secrets, payload leakage, unsafe exposure, unbounded retries, missing timeouts,
   dependency coupling, and unrelated changes.
9. Update the deliverable evidence, capability register, feature registry, risk register, and runbook inside this
   folder.
10. Leave status `READY FOR TEST` unless target-environment evidence supports a higher state.

## Architecture invariants

- Pin Langfuse application images and deployment packages by immutable, verified versions; never use `latest`.
- Run separate web and worker workloads.
- Keep state outside application pods and containers.
- Do not bundle production dependencies into the Langfuse application release.
- Use private networking and TLS; do not publish database, ClickHouse, Redis/Valkey, or object-storage management
  ports publicly.
- Use Azure Key Vault-backed secret injection for AKS; never commit credentials.
- Treat schema migrations as a controlled, observable, reversible release step.
- Provide resource requests/limits, topology spreading or anti-affinity, pod disruption budgets, readiness/liveness
  probes, graceful termination, and tested rolling updates before AKS release.
- Prefer Langfuse Public APIs, SDKs, and documented OTLP ingestion. Do not write directly to PostgreSQL or ClickHouse
  schemas or depend on undocumented tables.

## Privacy and security defaults

- Metadata-only tracing is the initial scope.
- Prompt capture is disabled by default.
- Response capture is disabled by default.
- Secrets and authorization values are prohibited.
- Direct personal identifiers are disabled by default.
- Apply an explicit metadata allowlist before export.
- Redact before data leaves LiteLLM; server-side masking is defense in depth, not the primary control.
- Trace export is fail open for the LiteLLM request path.
- Observability retries are bounded and independent of provider retries.
- Do not expose Langfuse administrative UI or APIs publicly without approved identity, TLS, ingress, and network
  controls.

## Feature controls

Optional integrations require platform controls such as:

```text
FEATURE_LANGFUSE_ENABLED=false
FEATURE_LANGFUSE_PAYLOAD_CAPTURE_ENABLED=false
```

When disabled, LiteLLM must not require Langfuse credentials, initialize the exporter, contact Langfuse, emit trace
data, or change provider behavior. When enabled, required configuration must be validated with explicit timeouts and
bounded retries.

## Required tests

Each applicable deliverable must test configuration/version contracts, healthy startup/readiness, disabled behavior,
missing and invalid credentials, dependency failure/recovery, streaming/non-streaming traces, correlation,
metadata allowlisting, payload/secret exclusion, provider-call count, tenant isolation, and release rollback as
applicable. Do not claim a test passed unless its command completed successfully and evidence is recorded.

## Documentation and completion

All Langfuse delivery records live in `docs/deliverables`, decisions in `docs/decisions`, runbooks in `docs/runbooks`,
and evidence in `docs/releases`, relative to this folder. At the end of the approved Langfuse roadmap, create
`docs/prompts/langfuse-private-environment-bootstrap.md` so the platform can be reproduced in another private
environment.

Do not commit, push, merge, deploy to AKS, create cloud resources, or mutate external services unless explicitly
requested.
