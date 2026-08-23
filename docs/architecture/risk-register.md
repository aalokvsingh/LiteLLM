# Risk register

Last assessed: 2026-08-12 (LLM-02)

| ID | Risk | Likelihood | Impact | Evidence | Recommended treatment | Owner | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| LLM-R01 | Mutable LiteLLM image changes behavior between pulls | Low | Critical | Stable 1.93.1 release digest pinned | Preserve digest pin and promote final images by digest | Platform | MITIGATED |
| LLM-R02 | No Compose or runtime evidence for the current service | High | High | Docker unavailable in assessment environment | Validate config, start stack, and collect smoke/failure evidence | Platform/SRE | OPEN |
| LLM-R03 | Gateway binds to all host interfaces without TLS/admin boundary | Medium | Critical | `${LITELLM_PORT}:4000` | Bind locally or place approved TLS/auth proxy and firewall | Security/SRE | OPEN |
| LLM-R04 | Duplicate stale and backup configs cause operator error | Medium | Medium | `config.yml` and tracked backup directory | Approve a focused cleanup after preserving history | Platform | OPEN |
| LLM-R05 | Exact provider/model artifacts are not reproducible | High | High | Host services and model tags lack versions/digests | Record Ollama, llama.cpp, GGUF, quantization, and checksums | ML Platform | OPEN |
| LLM-R06 | Database recovery is undocumented and untested | Medium | High | Named volume only; no backup/restore evidence | Add backup ownership, restore test, and recovery objectives | DBA/SRE | OPEN |
| LLM-R07 | Routing/fallback may duplicate or unexpectedly retry calls | Medium | High | Retry plus fallback config; no call-count test | Pin version and test failure classes/provider call count | Platform | OPEN |
| LLM-R08 | Rate limits and budgets may not enforce as documented | Medium | High | Helper exists; no negative tests | Test exhaustion, reset semantics, accounting, and concurrency | Platform | OPEN |
| LLM-R09 | Tenant isolation is undefined beyond key model list | Medium | High | No teams/service-account convention or isolation tests | Deliver teams/access model and negative isolation tests | Platform/Security | OPEN |
| LLM-R10 | Secrets can be weak or exposed through local operations | Medium | Critical | `.env` required; no validation/secret scan | Add startup validation, secret manager path, rotation and scanning | Security | OPEN |
| LLM-R11 | Operational visibility is insufficient | High | High | Health and spend logs only | Add correlation, metrics, alerts, and independent tracing in sequence | SRE | OPEN |
| LLM-R12 | Missing platform feature controls make optional dependencies unsafe to add | Low | Medium | LLM-02 renderer and Redis flag matrix | Apply the same explicit-control pattern to later optional integrations | Platform | MITIGATED |
| LLM-R13 | Documentation conflicts with the actual repository layout/state | High | Medium | Root docs describe absent deploy/guardrail files | Reconcile docs through scoped deliverables | Platform | OPEN |
| LLM-R14 | Required playbook path is missing | High | Medium | `AGENTS.md` reference cannot be opened | Restore/move authoritative document or update instruction references | Repository owner | OPEN |
| LLM-R15 | Free OpenRouter models can disappear, throttle, or change data policy | High | High | Free-tier external endpoints | Monitor failures; keep bounded fallback and reviewed paid option | Platform | OPEN |
| LLM-R16 | Response cache can retain sensitive prompts/responses for 600 seconds | Medium | High | Exact Redis response cache is explicitly enabled locally | Default the global flag off; use `no-store`, namespace isolation, and access control | Security/Platform | OPEN |

No risk was accepted or closed by LLM-00. Treatments are recommendations, not implemented changes.
