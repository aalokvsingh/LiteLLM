---
name: langfuse
description: Plan, implement, test, review, or document this repository's self-hosted Langfuse platform and LiteLLM observability integration for Docker and private AKS deployments.
---

# Langfuse platform delivery

Use this skill only for work under `services/langfuse` or an explicitly approved LiteLLM integration change.

## Start here

Read `AGENTS.md`, then route to the minimum folder-local documents needed:

- Architecture or dependencies: `docs/architecture/target-architecture.md` and `docs/decisions/`.
- Feature work: `docs/architecture/feature-registry.md` and the active record in `docs/deliverables/`.
- Security/privacy: `docs/decisions/ADR-0003-trace-data-policy.md` and `docs/architecture/risk-register.md`.
- AKS: `docs/decisions/ADR-0001-self-hosted-aks.md` and `docs/architecture/target-architecture.md`.
- LiteLLM tracing: `docs/decisions/ADR-0002-litellm-integration.md`.

Use current official Langfuse and LiteLLM documentation for version-sensitive interfaces. Do not infer environment
variables, health routes, image tags, chart fields, schemas, licensing, or product behavior.

## Delivery method

Before editing, explain one bounded capability, its before/after state, files, dependencies, tests, risks, exclusions,
and rollback. Implement only after the user understands the plan.

Keep Langfuse web/worker stateless and externalize PostgreSQL, ClickHouse, Redis/Valkey, and S3-compatible object
storage. Local dependency implementations belong in independent sibling services, not this folder.

Default to metadata-only, fail-open tracing. Never export prompts, responses, secrets, personal identifiers, or
arbitrary client metadata without a separately approved privacy deliverable. Verify exporter failure does not change
the client response or provider-call count.

For every runtime change, test healthy, disabled, misconfigured, unavailable, restart, recovery, and rollback behavior
as applicable. Validate Compose and rendered Helm/Kubernetes output, scan for secrets, review the full diff, and record
actual evidence before changing capability state.

End each deliverable at `READY FOR TEST` unless external release evidence exists. Do not automatically start the next
deliverable.
