# ADR-0003 — Day-zero trace-data policy

Status: Proposed for security/privacy review  
Date: 2026-08-23

## Decision

Day-zero tracing is metadata-only. Prompt and response payloads are excluded before data leaves LiteLLM. Langfuse
credentials, provider keys, authorization headers, database/Redis URLs, cookies, raw personal identifiers, and
arbitrary client metadata are prohibited.

## Approved initial fields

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
cache_hit
guardrail_decision
token_usage
cost
latency
status
error_class
```

Identifiers must be opaque, bounded, and reviewed for tenant isolation. Fields not on the allowlist are dropped.

## Controls

- `FEATURE_LANGFUSE_PAYLOAD_CAPTURE_ENABLED=false` is the production default.
- Redaction occurs in LiteLLM before export.
- Server-side ingestion masking, where licensed and approved, is defense in depth only.
- Raw payload capture requires a separate deliverable, non-production default, retention limit, access review,
  deletion procedure, and explicit approval.
- Trace export failure remains fail open. A redaction-control failure must not silently export unredacted payloads.
