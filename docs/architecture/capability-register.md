# Capability register

Last assessed: 2026-07-29 (LLM-00)

| Capability | Owner | State | Configuration | Dependency | Rollback | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| LiteLLM gateway | Platform | PARTIAL | `services/litellm/docker-compose.yml` | LiteLLM image, PostgreSQL | Redeploy prior image/config | Static configuration only |
| Local model aliases | Platform | PARTIAL | `services/litellm/config.yaml` | Ollama, llama.cpp | Restore prior config | Static configuration only |
| Load balancing | Platform | PARTIAL | `router_settings.routing_strategy` | Both model servers | Use explicit model aliases | Not runtime tested |
| Gemma-to-DeepSeek fallback | Platform | PARTIAL | `litellm_settings.fallbacks` | DeepSeek endpoint | Remove mapping/redeploy | Not failure tested |
| PostgreSQL control plane | Platform | PARTIAL | `DATABASE_URL` | PostgreSQL 16 | Restore config; retain volume | Health definition only |
| Master-key authentication | Platform | PARTIAL | `LITELLM_MASTER_KEY` | LiteLLM proxy | Restore previous secret/config | Negative tests absent |
| Virtual keys | Platform | MANUAL | `scripts/create-key.ps1` | PostgreSQL | Revoke generated key | Script inspection only |
| Key RPM/TPM limits | Platform | MANUAL | Key generation request | PostgreSQL/spend tracking | Replace or revoke key | Rejection tests absent |
| Key budgets | Platform | MANUAL | Key generation request, nominal prices | PostgreSQL/spend logs | Replace or revoke key | Accounting tests absent |
| Liveness/readiness | Platform | PARTIAL | Compose healthcheck, proxy endpoint | LiteLLM and PostgreSQL | Restore prior Compose | Runtime tests absent |
| Reproducible image | Platform | ABSENT | Mutable `LITELLM_IMAGE` | Container registry | Not defined | No pin/build metadata |
| Modular feature flags | Platform | ABSENT | None | None | Not defined | No renderer/tests |
| Redis routing/cache | Platform | ABSENT | None | Redis | Not applicable | Explicitly deferred |
| Metrics and tracing | Platform/SRE | ABSENT | None | Future Prometheus/Langfuse | Not applicable | None |
| Guardrails integration | Security/Platform | ABSENT | None in this service | Future guardrails service | Not applicable | None |
| Evaluation publishing | Quality/Platform | ABSENT | None | Future RabbitMQ/evaluation | Not applicable | None |

States reflect repository and configuration evidence, not production deployment evidence. Nothing is currently
classified as `WORKING AND TESTED`, `READY FOR RELEASE`, or `RELEASED`.
