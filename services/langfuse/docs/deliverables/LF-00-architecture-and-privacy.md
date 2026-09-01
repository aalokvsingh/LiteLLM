# LF-00 — Architecture and privacy decision

## Deliverable

```text
Deliverable ID: LF-00
Track: Langfuse
Name: Architecture, governance, dependency boundary, and day-zero privacy policy
Capability added: A reviewable production target and delivery contract for self-hosted Langfuse
Current state: Legacy Redis/ClickHouse VM prototypes without Langfuse application deployment
Target state: Folder-local governance and private-AKS architecture ready for LF-01
Feature flag: Contracts defined; no feature implemented
Dependencies: None at runtime for this documentation-only deliverable
```

## Capability delta

| Area | Before | After |
| --- | --- | --- |
| User capability | None | None; no runtime behavior intentionally changed |
| Operator capability | Conflicting VM dependency prototypes | Clear application/dependency ownership and AKS target |
| Security | Public dependency-port assumptions | Private networking and metadata-only policy required |
| Reliability | No failure-isolation contract | Fail-open, bounded exporter behavior specified |
| Observability | Langfuse absent | Trace capabilities and metadata contract defined |
| Configuration | No feature controls | Required platform-control contracts defined |
| Dependencies | Redis/ClickHouse mixed into folder | Four stateful dependencies externalized |

## Scope

In scope: nested instructions, legacy current-state cleanup, target architecture, self-hosting/AKS decision, LiteLLM
integration candidate, privacy policy, capability/feature/risk registers, and roadmap.

Out of scope: Langfuse image/version pin, Compose, Helm values, AKS resources, external dependency services, runtime
credentials, LiteLLM changes, cloud resources, or deployment.

## Evidence and validation

```text
Official architecture reviewed: web, worker, PostgreSQL, ClickHouse, Redis/Valkey, S3-compatible storage
Official Kubernetes guidance reviewed: Helm chart and external/bundled dependency options
Official LiteLLM integration reviewed: langfuse_otel callback and self-hosted OTLP endpoint
Privacy guidance reviewed: client-side masking primary; server-side masking is licensed defense in depth
Runtime tests: not applicable; no runtime capability added
```

Security: no secrets, prompts, responses, identifiers, or runtime configuration introduced. Legacy public-port
dependency prototypes were removed from this application-owned folder.

Rollback: restore the deleted legacy files and remove the LF-00 files. No service restart or data recovery is required.

Known limitations: exact Langfuse/chart/dependency versions, Azure service selections, licensing, migration behavior,
and runtime interfaces remain to be verified in LF-01.

Status: **READY FOR TEST**

Recommended next deliverable: **LF-01 — reproducible Langfuse web/worker deployment and external dependency contract
validation**. Do not begin it automatically.
