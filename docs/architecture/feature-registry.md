# Feature registry

Last assessed: 2026-07-29 (LLM-00)

| Feature | Current control | Default | Dependency | Disabled behavior | Status |
| --- | --- | --- | --- | --- | --- |
| PostgreSQL control plane | No platform feature flag | Always configured | PostgreSQL | Undefined; proxy startup depends on healthy DB in Compose | PARTIAL |
| Model routing | `config.yaml` model list | Enabled | Ollama and/or llama.cpp | Requires config edit and restart | PARTIAL |
| Load balancing | Duplicate `local-balanced` aliases | Enabled | Both model servers | Use explicit aliases; no flag | PARTIAL |
| Gemma fallback | `litellm_settings.fallbacks` | Enabled | llama.cpp/DeepSeek | Requires config edit and restart | PARTIAL |
| Spend logging | `disable_spend_logs: false` | Enabled | PostgreSQL | Native setting can disable; no platform flag/test | PARTIAL |
| Virtual keys | Manual API helper | Available when DB/auth work | PostgreSQL | No keys are created automatically | MANUAL |
| Rate limits | Per-key helper parameters | Applied to created key | PostgreSQL/LiteLLM | Omit limits by changing key workflow | MANUAL |
| Budgets | Per-key helper parameters | Applied to created key | Spend accounting | Omit budget by changing key workflow | MANUAL |
| Redis routing | None | Disabled | Redis | No Redis connection; single gateway only | ABSENT |
| Langfuse | None | Disabled | Langfuse | No client, credentials, connection, or export | ABSENT |
| Guardrails | None in LiteLLM service | Disabled | Guardrails service | No policy check in request path | ABSENT |
| Evaluation events | None | Disabled | RabbitMQ/evaluation service | No client, connection, or event emission | ABSENT |
| Prometheus | None | Disabled | Prometheus | No metrics integration configured | ABSENT |

The current repository has no platform-owned `FEATURE_<NAME>_ENABLED` mechanism. LLM-02 should establish that
mechanism; this assessment does not retrofit flags or imply that LiteLLM natively recognizes platform flags.
