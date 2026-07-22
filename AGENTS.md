# AGENTS.md

## Project

This repository contains a modular, production-oriented LiteLLM platform.

The platform includes:

* LiteLLM as the AI gateway.
* Langfuse as an independent LLM observability platform.
* A separate guardrails service.
* A separate evaluation service.
* PostgreSQL for persistent LiteLLM control-plane data.
* Redis for approved transient state, counters, routing coordination and caching.
* RabbitMQ for asynchronous evaluation events.
* Docker Compose for the initial deployment.
* Future compatibility with Kubernetes.

The authoritative delivery specification is:

```text
docs/prompts/litellm-modular-platform-delivery-playbook.md
```

Read this file before planning or implementing any deliverable.

---

# 1. Primary objective

Build the platform through small, independently releasable deliverables.

Every deliverable must add one clearly defined capability and must be:

* Modular.
* Configurable.
* Testable.
* Observable.
* Reversible.
* Documented.
* Independently deployable where practical.
* Safe to enable or disable.
* Compatible with the current working LiteLLM model-routing service.

Do not attempt to implement the complete platform in one task.

---

# 2. Delivery tracks

The project has two parallel delivery tracks.

## LiteLLM track

Deliverables use identifiers such as:

```text
LLM-00
LLM-01
LLM-02
```

This track covers:

* LiteLLM deployment.
* Configuration.
* Authentication.
* Authorization.
* Virtual keys.
* Teams.
* Rate limits.
* Budgets.
* Reliability.
* Redis.
* Guardrails.
* Evaluation publishing.
* Prometheus.
* Grafana.
* Enterprise identity.
* Caching.
* MCP.
* High availability.

## Langfuse track

Deliverables use identifiers such as:

```text
LF-00
LF-01
LF-02
```

This track covers:

* Langfuse architecture.
* Deployment or cloud connection.
* LiteLLM tracing.
* Correlation.
* Privacy controls.
* Failure isolation.
* Dashboards.
* Tenant-aware observability.
* Guardrail correlation.
* Evaluation scores.
* Datasets.
* Experiments.
* Prompt management.

One LiteLLM deliverable and one Langfuse deliverable may be developed in parallel.

Do not combine multiple deliverables into one pull request unless explicitly requested.

---

# 3. Architecture boundaries

Maintain these responsibilities.

## LiteLLM

LiteLLM is responsible for:

* Model aliases.
* Model routing.
* Provider selection.
* Authentication.
* Model authorization.
* Virtual keys.
* Teams.
* Rate limits.
* Budgets.
* Retries.
* Timeouts.
* Cooldowns.
* Fallbacks.
* Guardrail integration.
* Observability callbacks.
* Evaluation-event publishing.

LiteLLM must remain available when optional services are unavailable unless an explicitly approved security policy requires fail-closed behavior.

## Langfuse

Langfuse is responsible for:

* LLM traces.
* Generations.
* Sessions.
* Prompt-version correlation.
* Token and cost analysis.
* User feedback.
* Evaluation scores.
* Datasets.
* Experiments.
* Prompt management when enabled.

Langfuse is an observability dependency, not a LiteLLM availability dependency.

LiteLLM must continue serving requests when Langfuse is:

* Disabled.
* Unavailable.
* Slow.
* Restarting.
* Being upgraded.
* Returning authentication errors.

Langfuse failures must not trigger provider retries or duplicate provider requests.

## Prometheus and Grafana

Prometheus and Grafana are responsible for:

* Service availability.
* Infrastructure metrics.
* Gateway traffic.
* Latency.
* Error rates.
* Resource health.
* Dependency health.
* Alerting.
* SLO monitoring.

Langfuse must not replace Prometheus or Grafana.

## Guardrails service

The guardrails service is responsible for:

* Input policy checks.
* Output policy checks.
* PII and secret detection.
* Prompt-injection detection.
* Jailbreak detection.
* Content-policy enforcement.
* Tool-use policy enforcement.

Guardrail fail-open and fail-closed behavior must be explicitly defined per workload.

## Evaluation service

The evaluation service is responsible for:

* Asynchronous quality evaluation.
* Deterministic checks.
* Model-based evaluation.
* Business-rule validation.
* Quality score generation.
* Evaluation result publishing.

Evaluation must not block the LiteLLM request path.

## RabbitMQ

RabbitMQ is responsible for durable asynchronous event transport.

RabbitMQ publishing must use:

* Versioned event schemas.
* Bounded timeouts.
* Bounded retries.
* Dead-letter handling.
* Idempotency or deduplication rules.

## PostgreSQL

PostgreSQL is used for approved persistent data such as:

* LiteLLM virtual keys.
* Teams.
* Users.
* Budgets.
* Spend records.
* Control-plane configuration supported by LiteLLM.

Do not add unrelated application data to the LiteLLM database.

## Redis

Redis is used only for approved transient or cached state such as:

* Distributed rate-limit counters.
* Deployment cooldown state.
* Routing coordination.
* Authentication cache.
* Response cache.
* Temporary locks.
* Distributed counters.

Redis must not become the only persistent system of record.

---

# 4. Mandatory workflow

For every requested deliverable, follow this workflow.

## Step 1: Read project instructions

Read:

```text
AGENTS.md
docs/prompts/litellm-modular-platform-delivery-playbook.md
```

Then read any relevant nested `AGENTS.md` files.

## Step 2: Inspect before modifying

Inspect:

* Relevant source files.
* Current configuration.
* Existing tests.
* Docker Compose files.
* Environment templates.
* Dependency versions.
* Existing documentation.
* Current Git diff.

Do not overwrite working functionality without first understanding it.

## Step 3: State the capability change

Before implementation, state:

```text
Deliverable:
Capability added:
Current state:
Target state:
Files expected to change:
Dependencies:
Risks:
What is explicitly out of scope:
```

## Step 4: Produce a file-level plan

List:

* Files to create.
* Files to modify.
* Files to delete, only if necessary.
* Tests to add.
* Documentation to update.
* Validation commands to run.

Do not make unrelated changes.

## Step 5: Implement only the requested scope

Implement only the requested deliverable.

Do not:

* Begin later deliverables.
* Add speculative features.
* Perform broad refactoring unless required.
* Introduce enterprise-only functionality without clearly identifying it.
* Replace existing architecture without an approved decision.

## Step 6: Validate

Run all relevant available checks:

* Configuration validation.
* Formatting.
* Static analysis.
* Unit tests.
* Integration tests.
* Docker image build.
* Docker Compose configuration validation.
* Security checks.
* Disabled-feature tests.
* Dependency-unavailable tests.

Do not claim a command passed if it was not executed successfully.

## Step 7: Review the diff

Review all changes for:

* Secret leakage.
* Accidental unrelated changes.
* Missing tests.
* Breaking configuration changes.
* Missing feature flags.
* Missing timeouts.
* Unbounded retries.
* Unsafe logging.
* Tenant-data leakage.
* Accidental coupling.
* Unpinned dependencies.
* Missing rollback instructions.

## Step 8: Update documentation

Update the relevant deliverable record under:

```text
docs/deliverables/
```

Update as applicable:

```text
docs/architecture/capability-register.md
docs/architecture/feature-registry.md
docs/architecture/risk-register.md
docs/decisions/
docs/runbooks/
docs/releases/
```

## Step 9: Report evidence

At completion, report:

1. Capability added.
2. Files inspected.
3. Files changed.
4. Commands executed.
5. Test results.
6. Security findings.
7. Known limitations.
8. Feature flag state.
9. Rollback procedure.
10. Evidence still required.
11. Recommended next deliverable.

Leave the deliverable as `READY FOR TEST` unless release evidence is provided.

---

# 5. Modularity requirements

Every optional feature must have an explicit enable/disable mechanism.

Use platform-owned feature flags such as:

```text
FEATURE_<NAME>_ENABLED=true|false
```

Examples:

```text
FEATURE_DATABASE_ENABLED=false
FEATURE_VIRTUAL_KEYS_ENABLED=false
FEATURE_RATE_LIMITS_ENABLED=false
FEATURE_BUDGETS_ENABLED=false
FEATURE_REDIS_ROUTING_ENABLED=false
FEATURE_GUARDRAILS_ENABLED=false
FEATURE_LANGFUSE_ENABLED=false
FEATURE_LANGFUSE_PAYLOAD_CAPTURE_ENABLED=false
FEATURE_EVALUATION_EVENTS_ENABLED=false
FEATURE_PROMETHEUS_ENABLED=false
FEATURE_RESPONSE_CACHE_ENABLED=false
FEATURE_MCP_ENABLED=false
```

These variables are platform controls.

Do not assume LiteLLM or Langfuse natively recognizes a platform feature flag.

Implement the flag through an appropriate mechanism such as:

* Configuration rendering.
* Conditional callback registration.
* Docker Compose profiles.
* Startup scripts.
* Configuration overlays.
* Dependency injection.
* CI/CD variables.

## Disabled-feature behavior

When a feature is disabled:

* Do not initialize its client.
* Do not require its credentials.
* Do not connect to its dependency.
* Do not generate repeated connection failures.
* Do not block LiteLLM startup.
* Do not alter the normal request path.
* Do not transmit data to the disabled service.
* Emit one clear startup log indicating the disabled state.
* Provide a test proving that the optional dependency is not required.

## Enabled-feature behavior

When enabled:

* Validate required configuration.
* Fail startup clearly when mandatory configuration is missing.
* Use explicit timeouts.
* Use bounded retries.
* Emit structured logs.
* Emit relevant metrics.
* Expose status information.
* Define fail-open or fail-closed behavior.
* Include dependency-failure tests.
* Include rollback instructions.

---

# 6. Source and version rules

Use only documented interfaces unless explicitly approved otherwise.

For every deliverable:

* Inspect the pinned LiteLLM version.
* Inspect the pinned Langfuse version when relevant.
* Check official documentation for those versions.
* Check official release notes when behavior is version-sensitive.
* Check official source code when documentation is ambiguous.
* Identify beta or experimental behavior.
* Identify open-source and licensed functionality.
* Identify deprecated configuration.
* Document version constraints.
* Document migration considerations.

Do not invent:

* LiteLLM configuration keys.
* Langfuse configuration keys.
* API routes.
* Callback names.
* Metadata fields.
* Environment variables.
* Database schemas.
* Product behavior.

Pin:

* Container images.
* Python packages.
* Important development tools.
* CI actions where practical.

Do not use:

```text
latest
```

for production dependencies.

---

# 7. Security rules

## Secrets

Never commit:

* Provider API keys.
* LiteLLM master keys.
* Langfuse secret keys.
* Database passwords.
* Redis passwords.
* RabbitMQ passwords.
* Encryption keys.
* JWT signing keys.
* TLS private keys.
* Real access tokens.

Use:

* Environment variables.
* Secret files excluded from Git.
* Docker secrets.
* External secret managers.
* CI/CD secret stores.

Update `.env.example` with names and safe placeholders only.

## Logging

Do not log by default:

* Authorization headers.
* Provider API keys.
* LiteLLM virtual keys.
* Database connection strings containing credentials.
* Raw secrets.
* Raw prompts.
* Raw responses.
* Personal identifiers.
* Guardrail-matched sensitive content.

Raw prompt and response capture must be explicitly enabled.

Redaction must happen before data leaves the process.

## Network exposure

Do not expose administrative interfaces publicly without explicit approval.

Use least privilege for:

* Database users.
* Redis credentials.
* RabbitMQ users.
* Langfuse project credentials.
* LiteLLM administrative credentials.
* Service-to-service authentication.

## Tenant isolation

Review every feature for isolation across:

* Virtual keys.
* Teams.
* Budgets.
* Logs.
* Traces.
* Metrics.
* Caches.
* Evaluation events.
* Guardrail policies.
* Langfuse projects.

Do not use high-cardinality or sensitive values in Prometheus labels.

---

# 8. Reliability rules

Every network dependency must have:

* Connection timeout.
* Request timeout.
* Bounded retry count.
* Backoff strategy.
* Failure classification.
* Health or status evidence.
* Recovery behavior.

Do not use unbounded retries.

Do not connect observability retries to LLM provider retries.

An observability export failure must not result in a second provider call.

Document retry behavior for:

* LLM providers.
* Langfuse.
* Guardrails.
* RabbitMQ.
* Redis.
* PostgreSQL.
* Evaluation callbacks.

Test:

* DNS failure.
* Connection refusal.
* Timeout.
* Invalid credentials.
* Dependency restart.
* Container restart.
* Partial outage.
* Feature disabled.

---

# 9. Langfuse-specific rules

Langfuse monitoring begins from day zero but remains independent.

## Integration method

For the pinned versions, compare the officially supported:

* LiteLLM native Langfuse callback.
* OpenTelemetry export to Langfuse.

Select one primary integration method.

Do not enable multiple trace exporters without proving that duplicate traces will not be generated.

## Default data policy

Default production behavior:

```text
Langfuse metadata tracing: enabled when FEATURE_LANGFUSE_ENABLED=true
Prompt capture: disabled
Response capture: disabled
Secret capture: prohibited
Direct personal identifiers: disabled
PII redaction: enabled
Trace export failure: fail open
```

## Required trace fields

Use approved fields such as:

```text
request_id
trace_id
session_id
application_id
team_id
environment
model_alias
provider
release_version
prompt_version
fallback_used
guardrail_decision
```

Do not transmit arbitrary client metadata.

Use a metadata allowlist.

## Failure isolation

LiteLLM must continue serving requests when Langfuse is unavailable.

Validate that:

* Provider-call count remains unchanged.
* Client status remains unchanged.
* Langfuse failure is logged.
* Langfuse failure is measurable.
* Telemetry overhead remains bounded.
* Shutdown flush behavior is documented.

## Prompt management

Do not introduce Langfuse prompt management during basic tracing deliverables.

When prompt management is implemented:

* Use versioned prompts.
* Use environment labels.
* Define ownership.
* Define approval status.
* Provide a local or cached fallback.
* Define retrieval timeout.
* Test Langfuse unavailability.
* Never make prompt retrieval an unhandled single point of failure.

---

# 10. Guardrails rules

Guardrails run as a separate service.

Use a stable, versioned API contract.

Every guardrail integration must define:

* Policy identifier.
* Request schema.
* Response schema.
* Decision values.
* Timeout.
* Retry behavior.
* Failure behavior.
* Correlation identifiers.
* Metrics.
* Audit fields.

Supported decisions should be explicit, such as:

```text
allow
mask
block
```

For every workload, document:

```text
Guardrail failure policy: fail-open or fail-closed
```

Do not change this policy without explicit approval.

Blocked pre-request calls must not reach the LLM provider.

---

# 11. Evaluation rules

Evaluation must be asynchronous unless explicitly approved otherwise.

Use RabbitMQ for event transport.

Every event must include:

* Schema version.
* Event identifier.
* Request identifier.
* Trace identifier.
* Timestamp.
* Environment.
* Application identifier.
* Team identifier where approved.
* Model alias.
* Provider metadata.
* Token usage where available.
* Cost where available.
* Guardrail outcome where available.
* Sampling reason.
* Data-classification metadata.

Avoid raw prompts and responses by default.

Implement:

* Publisher timeout.
* Publisher retry.
* Dead-letter handling.
* Idempotency or deduplication.
* Consumer acknowledgement rules.
* Poison-message handling.
* Replay procedure.

Evaluation service availability must not determine whether an LLM request succeeds.

---

# 12. Testing requirements

Each deliverable must include applicable tests from the following categories.

## Unit tests

Test:

* Configuration parsing.
* Feature-flag logic.
* Validation.
* Redaction.
* Retry classification.
* Event creation.
* Policy selection.
* Error handling.

## Integration tests

Test:

* LiteLLM with the relevant dependency.
* Enabled feature.
* Disabled feature.
* Missing credentials.
* Invalid credentials.
* Unavailable dependency.
* Timeout.
* Restart and recovery.
* Correlation IDs.
* Data isolation.
* Streaming where applicable.
* Non-streaming requests.

## Docker tests

Validate:

```bash
docker compose config
docker compose build
docker compose up
docker compose ps
docker compose logs
```

Use the actual repository Compose files.

## Negative tests

Test unauthorized and invalid behavior explicitly.

Examples:

* Unauthorized model.
* Invalid virtual key.
* Expired key.
* Rate-limit exceeded.
* Budget exceeded.
* Provider unavailable.
* Langfuse unavailable.
* Guardrails unavailable.
* RabbitMQ unavailable.
* Redis unavailable.
* PostgreSQL unavailable.

## Disabled-feature tests

Every optional feature must have a test proving:

* The service starts with the feature disabled.
* Credentials are not required.
* The dependency is not contacted.
* Core routing still works.
* No feature-specific data is emitted.

---

# 13. Command execution rules

Prefer repository-provided commands.

Inspect the `Makefile`, scripts and CI configuration before running commands.

Common commands may include:

```bash
make lint
make test
make unit-test
make integration-test
make build
make compose-config
make up
make down
```

Use only commands that exist or add them as part of the requested deliverable.

Do not report unavailable commands as successful.

Do not run destructive commands without explicit approval.

Destructive actions include:

* Dropping databases.
* Deleting persistent volumes.
* Purging RabbitMQ queues.
* Deleting Langfuse projects.
* Deleting production traces.
* Rotating active production secrets.
* Force-pushing branches.
* Removing deployed infrastructure.

---

# 14. Git rules

Use one branch per deliverable.

Recommended branch format:

```text
feature/LLM-01-reproducible-build
feature/LLM-02-modular-configuration
feature/LF-01-langfuse-deployment
feature/LF-02-basic-tracing
```

Keep commits focused.

Recommended commit format:

```text
LLM-02: add modular feature configuration
LLM-02: add configuration validation tests
LLM-02: document feature enablement
```

Do not include unrelated formatting or refactoring.

Before completion, report:

```text
git status
git diff --stat
git diff
```

Do not commit or push unless explicitly requested.

Do not merge pull requests.

Do not mark a deliverable released solely because a branch or pull request exists.

---

# 15. Documentation requirements

Each deliverable must create or update:

```text
docs/deliverables/<DELIVERABLE-ID>-<name>.md
```

The document must include:

* Capability added.
* Before and after state.
* Scope.
* Architecture.
* Configuration.
* Files changed.
* Security review.
* Test plan.
* Verification commands.
* Failure tests.
* Observability.
* Rollback.
* Acceptance criteria.
* Known limitations.
* Release state.
* Evidence.

Update the capability register after every deliverable.

Suggested capability states:

```text
ABSENT
PARTIAL
MANUAL
WORKING
WORKING AND TESTED
READY FOR RELEASE
RELEASED
RELEASED BUT DISABLED
DISABLED
BLOCKED
```

Do not mark a capability `WORKING AND TESTED` unless evidence exists.

---

# 16. Required deliverable response format

Use this format when reporting work.

## Deliverable

```text
Deliverable ID:
Track:
Name:
Capability added:
Current state:
Target state:
Feature flag:
Dependencies:
```

## Capability delta

| Area                | Before | After |
| ------------------- | ------ | ----- |
| User capability     |        |       |
| Operator capability |        |       |
| Security            |        |       |
| Reliability         |        |       |
| Observability       |        |       |
| Configuration       |        |       |
| Dependencies        |        |       |

## Scope

```text
In scope:
Out of scope:
Assumptions:
Risks:
```

## Files

```text
Created:
Modified:
Deleted:
```

## Commands executed

For every command, report:

```text
Command:
Result:
Exit status:
Important output:
```

## Tests

```text
Passed:
Failed:
Skipped:
Not available:
```

## Security and privacy

Report:

```text
Secrets introduced:
Data exported:
Prompts exported:
Responses exported:
User identifiers exported:
Tenant isolation impact:
Fail-open or fail-closed behavior:
```

## Feature behavior

Report:

```text
Enabled behavior:
Disabled behavior:
Misconfigured behavior:
Dependency-unavailable behavior:
Restart required:
```

## Evidence

```text
Evidence collected:
Evidence still required:
Known limitations:
```

## Status

Use one:

```text
NOT STARTED
IN PROGRESS
BLOCKED
READY FOR TEST
TESTED
READY FOR RELEASE
RELEASED
RELEASED BUT DISABLED
DISABLED
```

## Next deliverable

State the next recommended deliverable without implementing it.

---

# 17. Completion criteria

A deliverable is not complete merely because code exists.

Before marking a deliverable complete, confirm:

```text
[ ] The requested capability is implemented.
[ ] Existing LiteLLM model routing still works.
[ ] Enabled behavior is tested.
[ ] Disabled behavior is tested.
[ ] Optional dependencies are not required when disabled.
[ ] Required configuration is validated.
[ ] Failure behavior matches the approved policy.
[ ] Timeouts are explicit.
[ ] Retries are bounded.
[ ] Secrets are not committed.
[ ] Sensitive data is not logged unexpectedly.
[ ] Tenant isolation has been reviewed.
[ ] Unit tests pass.
[ ] Integration tests pass where available.
[ ] Docker configuration validates.
[ ] Operational evidence exists.
[ ] Rollback procedure exists.
[ ] Rollback has been tested where practical.
[ ] Documentation is updated.
[ ] Capability register is updated.
[ ] No later deliverable was silently implemented.
```

Leave the status as `READY FOR TEST` when external runtime evidence is still required.

---

# 18. Initial execution order

Unless the current-state assessment identifies blockers, use this order.

## LiteLLM track

```text
LLM-00
LLM-01
LLM-02
LLM-03
LLM-04
LLM-05
LLM-06
LLM-07
LLM-08
LLM-09
LLM-10
LLM-11
LLM-12
```

## Parallel Langfuse day-zero track

```text
LF-00
LF-01
LF-02
LF-03
LF-04
LF-05
```

The minimum day-zero Langfuse release requires:

* An approved deployment model.
* A reachable Langfuse project.
* Successful LiteLLM traces.
* Failed LiteLLM traces.
* Correlation identifiers.
* Environment metadata.
* Privacy controls.
* Prompt capture disabled by default.
* Response capture disabled by default.
* Failure-isolation tests.
* Proof that LiteLLM continues working during a Langfuse outage.

---

# 19. Prohibited behavior

Do not:

* Implement the whole roadmap in one task.
* Invent configuration.
* Use unpinned production images.
* Commit secrets.
* Enable raw payload capture by default.
* Make Langfuse mandatory for LiteLLM availability.
* Make evaluation synchronous without approval.
* Use unbounded retries.
* Add silent fallbacks.
* Share tenant caches without isolation.
* expose administrative interfaces publicly without approval.
* Perform destructive database changes without approval.
* Change guardrail failure policy without approval.
* Mark work complete without evidence.
* Claim tests passed when they were not run.
* Hide errors or skipped validation.
* Perform a production deployment unless explicitly requested.

---

# 20. First task behavior

When asked to start `LLM-00`:

* Inspect the repository.
* Do not modify production behavior.
* Map existing functionality.
* Identify completed, partial and missing capabilities.
* Create the current-state assessment.
* Create or update the feature registry.
* Create or update the risk register.
* Recommend the smallest next deliverable.

When asked to start `LF-00`:

* Do not deploy Langfuse yet.
* Compare Langfuse Cloud and self-hosted operation.
* Identify data residency and privacy requirements.
* Identify environment and project strategy.
* Compare supported LiteLLM integration methods.
* Define the day-zero trace-data policy.
* Define failure-isolation requirements.
* Create the Langfuse architecture decision.
* Recommend `LF-01`.

Do not begin later deliverables automatically.
