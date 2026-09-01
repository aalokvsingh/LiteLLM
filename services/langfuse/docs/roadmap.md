# Langfuse delivery roadmap

| Order | Deliverable | Capability | Runtime change |
| --- | --- | --- | --- |
| 1 | LF-00 | Architecture, governance, privacy, dependency boundaries | None |
| 2 | LF-01 | Reproducible web/worker deployment and external dependency validation | Langfuse only |
| 3 | LF-02 | Basic metadata-only LiteLLM tracing | Narrow LiteLLM integration |
| 4 | LF-03 | Correlation IDs, sessions, applications, teams, environment/release metadata | Integration metadata |
| 5 | LF-04 | Enforced privacy, redaction, retention, deletion | Integration and Langfuse controls |
| 6 | LF-05 | Failure isolation and provider-call-count proof | Tests/exporter behavior |
| 7 | LF-06 | Private AKS packaging, security, scaling, migration, rollback | AKS deployment |
| 8 | LF-07 | Dashboards and cost analysis | Langfuse configuration |
| 9 | LF-08 | Tenant-aware observability and access tests | Projects/identity |
| 10 | LF-09 | Guardrail correlation | Metadata only |
| 11 | LF-10 | Asynchronous evaluation scores | Evaluation integration |
| 12 | LF-11 | Datasets and experiments | Quality workflows |
| 13 | LF-12 | Prompt management with local/cached fallback | Optional request-path feature |
| 14 | LF-13 | HA, recovery, and final portability prompt | Release hardening |

Each deliverable stops after its own implementation, tests, evidence, rollback, and documentation. Later deliverables
must not be silently included.
