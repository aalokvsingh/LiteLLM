# Feature registry

Last assessed: 2026-08-12 (LLM-02)

| Feature | Current control | Default | Dependency | Disabled behavior | Status |
| --- | --- | --- | --- | --- | --- |
| PostgreSQL control plane | No platform feature flag | Always configured | PostgreSQL | Undefined; proxy startup depends on healthy DB in Compose | PARTIAL |
| Model routing | `config.yaml` model list | Enabled | Ollama and/or llama.cpp | Requires config edit and restart | PARTIAL |
| Load balancing | Four `chat-free` deployments | Enabled | OpenRouter | Use a direct alias or restore prior image | READY FOR TEST |
| Ordered fallback | `litellm_settings.fallbacks` | Enabled | OpenRouter | Per-key/request disable supported; global change requires image rebuild | WORKING |
| Spend logging | `disable_spend_logs: false` | Enabled | PostgreSQL | Native setting can disable; no platform flag/test | PARTIAL |
| Virtual keys | Manual API helper | Available when DB/auth work | PostgreSQL | No keys are created automatically | MANUAL |
| Rate limits | Per-key helper parameters | Applied to created key | PostgreSQL/LiteLLM | Omit limits by changing key workflow | MANUAL |
| Budgets | Per-key helper parameters | Applied to created key | Spend accounting | Omit budget by changing key workflow | MANUAL |
| Redis routing | `FEATURE_REDIS_ROUTING_ENABLED` | Disabled | Shared Redis | Redis settings omitted; no credentials/client required | READY FOR TEST |
| Exact response cache | `FEATURE_RESPONSE_CACHE_ENABLED` | Disabled | Shared Redis | Cache disabled and Redis cache settings omitted | READY FOR TEST |
| Redis auth cache | `FEATURE_REDIS_AUTH_CACHE_ENABLED` | Disabled | Shared Redis | Auth cache disabled; no Redis cache client unless response cache is enabled | READY FOR TEST |
| Langfuse | None | Disabled | Langfuse | No client, credentials, connection, or export | ABSENT |
| Guardrails | None in LiteLLM service | Disabled | Guardrails service | No policy check in request path | ABSENT |
| Evaluation events | None | Disabled | RabbitMQ/evaluation service | No client, connection, or event emission | ABSENT |
| Prometheus | None | Disabled | Prometheus | No metrics integration configured | ABSENT |

These platform-owned flags are rendered into LiteLLM's documented configuration at container startup; LiteLLM does
not natively consume the `FEATURE_*` variables. Enabling any Redis feature validates its endpoint and secret first.
