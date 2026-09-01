# ADR-0001 — Self-hosted Langfuse on private AKS

Status: Proposed for architecture review  
Date: 2026-08-23

## Decision

Build a self-hosted Langfuse v4 platform for private AKS. Run Langfuse web and worker as separate stateless
Deployments. Keep PostgreSQL, ClickHouse, Redis/Valkey, and S3-compatible object storage external to the Langfuse
application release and independently operated.

Use local Docker only for development and integration testing. Docker Compose is not the production topology.

## Rationale

The target is a reproducible private environment with data-residency and network control. Current Langfuse
architecture requires two application containers and four stateful dependencies. External ownership prevents the
application chart from silently creating single-node production data stores and enables independent HA, upgrades,
backup, recovery, and security controls.

## Kubernetes packaging

Evaluate the community-maintained Langfuse Helm chart v2.x as the initial packaging interface. Pin the selected chart
and Langfuse image by verified versions/digests, disable bundled dependencies, render manifests in CI, inspect
transitive images, and validate them against AKS policy. If the chart cannot meet these requirements, use a narrowly
maintained platform chart inside this folder rather than patching generated resources manually.

## Consequences

- LF-01 must verify the exact stable Langfuse release and dependency version matrix.
- Each external dependency needs a separate deliverable/service outside this folder.
- Production costs and operational complexity are higher than Langfuse Cloud or single-node Compose.
- No AKS or runtime behavior is implied by this architecture decision.
