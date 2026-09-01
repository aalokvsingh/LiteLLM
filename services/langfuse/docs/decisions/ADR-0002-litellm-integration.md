# ADR-0002 — LiteLLM to Langfuse integration

Status: Proposed; verify against pinned LiteLLM 1.93.1 in LF-02  
Date: 2026-08-23

## Decision

Use LiteLLM's documented `langfuse_otel` callback as the primary integration candidate, targeting the self-hosted
Langfuse OTLP endpoint. Do not enable another Langfuse exporter simultaneously. A single exporter avoids duplicate
traces and provides a standards-based correlation path.

## Runtime contract

```text
FEATURE_LANGFUSE_ENABLED=false
FEATURE_LANGFUSE_PAYLOAD_CAPTURE_ENABLED=false
LANGFUSE_PUBLIC_KEY=<secret>
LANGFUSE_SECRET_KEY=<secret>
LANGFUSE_OTEL_HOST=<private base URL>
```

The `FEATURE_*` variables are platform controls and are not assumed to be recognized natively by LiteLLM. LF-02 must
implement conditional rendering and validate credentials only when tracing is enabled.

## Reliability contract

- Export is asynchronous where supported.
- Timeouts and retry counts are explicit and bounded.
- Export failure is fail open for the client request.
- Callback failure does not trigger provider retry or fallback.
- Provider-call count remains one during Langfuse DNS, refusal, timeout, authentication, restart, and upgrade tests.
- Disabled mode initializes no exporter and contacts no Langfuse endpoint.

LF-02 may make narrowly scoped changes under `services/litellm` after review. Langfuse plans, evidence, and runbooks
remain in this folder.
