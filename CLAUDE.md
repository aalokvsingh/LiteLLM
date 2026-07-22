# Claude Code Project Instructions

@AGENTS.md

The authoritative platform delivery playbook is:

@docs/prompts/litellm-modular-platform-delivery-playbook.md

## Claude-specific execution rules

- Read the applicable deliverable from the delivery playbook before making changes.
- Work on only the requested deliverable.
- Inspect the repository and current Git diff before modifying files.
- Preserve existing working LiteLLM model routing.
- Do not implement later deliverables unless explicitly requested.
- Do not commit secrets, credentials, tokens, or production values.
- Do not perform destructive database, Redis, RabbitMQ, Docker volume, or Git operations without explicit approval.
- Do not commit, push, merge, or deploy unless explicitly requested.
- Run available validation and tests after implementation.
- Report failed, skipped, or unavailable tests accurately.
- Review the final diff for unrelated changes and sensitive data.
- Leave deliverables as READY FOR TEST until runtime evidence confirms completion.

## Required task workflow

For each requested deliverable:

1. Read `AGENTS.md`.
2. Read the relevant section of the platform delivery playbook.
3. Inspect relevant source, configuration, tests, and documentation.
4. State the capability being added.
5. State what is explicitly out of scope.
6. Produce a file-level implementation plan.
7. Implement only the requested capability.
8. Run available validation and tests.
9. Review the complete Git diff.
10. Update the deliverable and capability documentation.
11. Report commands, results, limitations, rollback, and remaining evidence.

## Safety boundaries

Ask for explicit approval before:

- Dropping or recreating databases.
- Removing Docker volumes.
- Purging RabbitMQ queues.
- Deleting Langfuse projects or trace data.
- Rotating production credentials.
- Changing guardrail fail-open or fail-closed policies.
- Enabling raw prompt or response capture.
- Exposing administrative services publicly.
- Force-pushing Git branches.
- Deploying to production.

## Initial deliverable commands

When instructed to start the LiteLLM assessment:

```text
Start LLM-00
