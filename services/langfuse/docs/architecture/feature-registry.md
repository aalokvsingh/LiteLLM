# Feature registry

Last assessed: 2026-08-23 (LF-00)

| Feature | Platform control | Default | Disabled behavior | State |
| --- | --- | --- | --- | --- |
| Langfuse trace export | `FEATURE_LANGFUSE_ENABLED` | `false` | No client, credentials, connection, or trace export | PLANNED |
| Prompt/response capture | `FEATURE_LANGFUSE_PAYLOAD_CAPTURE_ENABLED` | `false` | Prompts and responses excluded before export | PLANNED |
| Correlation metadata | Approved allowlist | Minimal | No arbitrary client metadata exported | PLANNED |
| Client-side redaction | Future explicit configuration | Enabled with export | No sensitive data leaves LiteLLM | PLANNED |
| Server-side ingestion masking | License/architecture decision required | Disabled | Client-side policy remains mandatory | DEFERRED |
| User feedback | Future explicit control | Disabled | No feedback submitted | DEFERRED |
| Evaluation scores | Future explicit control | Disabled | No score ingestion | DEFERRED |
| Prompt management | Future explicit control | Disabled | No runtime prompt-retrieval dependency | DEFERRED |

These are platform contracts, not native Langfuse environment variables. Later deliverables must implement and prove
disabled behavior.
