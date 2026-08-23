# Capability register

Last assessed: 2026-08-12 (LLM-02)

| Capability | Owner | State | Configuration | Dependency | Rollback | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| LiteLLM gateway | Platform | PARTIAL | `services/litellm/docker-compose.yml` | LiteLLM image, PostgreSQL | Redeploy prior image/config | Static configuration only |
| OpenRouter model aliases | Platform | WORKING | `services/litellm/config.yaml` | OpenRouter | Restore prior image | Model list and live request verified 2026-08-12 |
| Load balancing | Platform | READY FOR TEST | `chat-free`, `simple-shuffle` | Four OpenRouter free endpoints | Use direct aliases/restore prior image | Configuration validated; distribution test pending |
| Ordered model fallback | Platform | WORKING | `litellm_settings.fallbacks` | OpenRouter free endpoints | Restore prior image | Requested GPT-OSS fell back to North Code successfully |
| PostgreSQL control plane | Platform | PARTIAL | `DATABASE_URL` | PostgreSQL 16 | Restore config; retain volume | Health definition only |
| Master-key authentication | Platform | PARTIAL | `LITELLM_MASTER_KEY` | LiteLLM proxy | Restore previous secret/config | Negative tests absent |
| Virtual keys | Platform | MANUAL | `scripts/create-key.ps1` | PostgreSQL | Revoke generated key | Script inspection only |
| Key RPM/TPM limits | Platform | MANUAL | Key generation request | PostgreSQL/spend tracking | Replace or revoke key | Rejection tests absent |
| Key budgets | Platform | MANUAL | Key generation request, nominal prices | PostgreSQL/spend logs | Replace or revoke key | Accounting tests absent |
| Liveness/readiness | Platform | PARTIAL | Compose healthcheck, proxy endpoint | LiteLLM and PostgreSQL | Restore prior Compose | Runtime tests absent |
| Reproducible image | Platform | READY FOR TEST | LiteLLM 1.93.1 signed digest | GHCR | Redeploy previous final image digest | Build and image-contract tests passed locally |
| Modular feature flags | Platform | READY FOR TEST | Three `FEATURE_*_ENABLED` Redis controls | None when disabled | Set flags false and restart | Rendering matrix, invalid/missing configuration tests passed |
| Redis routing/cache | Platform | READY FOR TEST | Startup-rendered `router_settings`, `cache_params` | Shared Redis only when enabled | Disable relevant flags and restart | Enabled cache ping/cache hit plus disabled rendered-config test |
| Metrics and tracing | Platform/SRE | ABSENT | None | Future Prometheus/Langfuse | Not applicable | None |
| Guardrails integration | Security/Platform | ABSENT | None in this service | Future guardrails service | Not applicable | None |
| Evaluation publishing | Quality/Platform | ABSENT | None | Future RabbitMQ/evaluation | Not applicable | None |

States reflect repository and configuration evidence, not production deployment evidence. Nothing is currently
classified as `WORKING AND TESTED`, `READY FOR RELEASE`, or `RELEASED`.
