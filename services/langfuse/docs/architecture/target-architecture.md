# Target architecture

## Capability boundary

Langfuse will provide LLM traces/observations and sessions; requested and actual model/provider metadata; token, cost,
latency, cache, fallback, and error analysis; and later user feedback, evaluation scores, datasets, experiments, and
prompt management.

Langfuse will not provide gateway routing, authentication, rate limits, budgets, guardrail enforcement, asynchronous
event transport, evaluation execution, or infrastructure/SLO monitoring.

## Application and data flow

```text
Application -> LiteLLM -> provider
                  |
                  | bounded, fail-open OTLP metadata
                  v
          private Langfuse web/API pods
                  |
        raw ingestion to S3-compatible storage
                  |
           queue reference in Redis/Valkey
                  |
             Langfuse worker pods
                  |
          observations into ClickHouse

Langfuse web/worker -> PostgreSQL for transactional data
```

The provider request path must not depend on Langfuse availability. Application pods contain no persistent state.

## Dependency contracts

| Dependency | Langfuse use | Production requirement | Ownership |
| --- | --- | --- | --- |
| PostgreSQL | Users, organizations, projects, keys, prompts, datasets, configuration | Supported version, HA, private endpoint, TLS, backup/PITR | Independent service |
| ClickHouse | Observations, traces, scores, analytical queries | Compatible version/schema, HA, private endpoint, TLS, recovery | Independent service |
| Redis/Valkey | Ingestion queue coordination and cache | Supported version, `noeviction`, HA, TLS/private endpoint | Independent service |
| S3-compatible storage | Raw events, media, exports | Versioning/retention, encryption, private access, recovery | Independent service |

Azure Blob Storage must not be assumed compatible with Langfuse's S3 interface without documented and tested support.
The object-storage implementation is deferred to its independent dependency deliverable.

## Private AKS target

- Private AKS cluster and private dependency endpoints.
- Separate web and worker Deployments with independent scaling.
- Ingress TLS and approved enterprise identity before UI exposure.
- Azure Key Vault-backed secret injection; no credentials in Helm values or images.
- At least two application replicas when HA tests are complete.
- Resource requests/limits, topology spreading, disruption budgets, probes, and graceful termination.
- Controlled migration step before application rollout.
- Pinned Langfuse image digest and pinned, rendered, policy-validated chart package.
- Network policies limiting web/worker egress to documented dependencies.
- Platform metrics/logs exported independently from Langfuse trace data.

The community-maintained Langfuse Helm chart is a candidate packaging interface, not an implicitly trusted release.
LF-01/LF-06 must pin it, review transitive images, render manifests, and validate AKS/security policy before use.

## Availability and recovery

LiteLLM tracing is fail open. Production release requires independently tested dependency recovery, rolling updates,
queue replay, backup/restore, and rollback without direct schema manipulation.
