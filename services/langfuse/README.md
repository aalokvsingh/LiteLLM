# Langfuse platform

This folder owns the self-hosted Langfuse application platform, its LiteLLM observability contract, local validation,
private-AKS deployment configuration, tests, runbooks, release evidence, and final portability prompt.

Langfuse provides LLM traces and observations, sessions, token/cost/latency analysis, user feedback, scores, datasets,
experiments, and optional prompt management. The first implementation phase is intentionally smaller: metadata-only
LiteLLM tracing with prompt and response capture disabled and exporter failure isolated from the LLM request path.

Langfuse does not replace LiteLLM routing/authentication/budgets, Prometheus/Grafana infrastructure monitoring,
guardrail enforcement, RabbitMQ, or the evaluation service.

## Status

```text
Current deliverable: LF-00 architecture and privacy decision
Application deployment: not implemented
LiteLLM integration: not implemented
AKS deployment: not implemented
Release state: READY FOR TEST (architecture only)
```

PostgreSQL, ClickHouse, Redis/Valkey, and S3-compatible object storage are separate services with independent
lifecycle, tests, backup, recovery, and security ownership.

Start with:

- [Target architecture](docs/architecture/target-architecture.md)
- [Delivery roadmap](docs/roadmap.md)
- [LF-00 record](docs/deliverables/LF-00-architecture-and-privacy.md)
- [Self-hosted AKS decision](docs/decisions/ADR-0001-self-hosted-aks.md)
- [LiteLLM integration decision](docs/decisions/ADR-0002-litellm-integration.md)
- [Trace-data policy](docs/decisions/ADR-0003-trace-data-policy.md)
- [Official references](docs/official-references.md)

No command in LF-00 starts or changes a runtime service.
