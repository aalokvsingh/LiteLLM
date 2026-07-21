# LiteLLM Platform — Architecture & Delivery Blueprint

**A complete, follow-along reference to build an enterprise LLM Gateway (routing + guardrails + evaluation +
governance) from scratch.**

| | |
|---|---|
| **Document type** | Architecture + HLD/LLD + Delivery plan + Go-to-market |
| **Audience** | Platform/GenAI engineers, architects, security, SRE, engineering leadership |
| **Status legend** | ✅ Built · 🟡 In progress · 🔜 Pipeline |
| **Owner** | Platform / GenAI team |
| **Version** | 1.0 |

> How to use this document: Sections 1–6 are the pitch and architecture (for everyone). Sections 7–9 are the
> engineering spec (HLD/LLD). Sections 10–12 are the build/run playbook. Sections 13–17 cover enterprise
> completeness, adoption, and go-to-market. Follow Section 12's ordered deliverables to build the whole thing.

---

## 1. Agenda

1. Why an LLM Gateway — the problem and the objective
2. Enterprise value & benefits (any company size)
3. Platform architecture (context → components → request flow)
4. Capabilities: routing, guardrails, evaluation, budgeting, rate limits, logging/monitoring
5. HLD and LLD (per service)
6. Deployment: Docker services, POC vs Production
7. Ordered delivery plan (what to build, in what order)
8. Making it enterprise-complete (auth, secrets, HA/DR, CI/CD, compliance, cost)
9. Adoption & go-to-market
10. Risks, Q&A, next steps

---

## 2. Objective

Provide a **single, governed entry point** for every LLM call in the organization so that teams can build GenAI
applications quickly and safely, while the platform team retains central control over **cost, security, quality,
and reliability**.

Concretely, the platform must:
- **Route** requests across multiple models/providers with fallbacks, retries, and caching.
- **Enforce guardrails** on both inputs and outputs (PII, prompt injection, toxicity, secrets).
- **Evaluate** response quality and safety continuously.
- **Govern** spend with budgets and rate/token limits per key/team/user.
- **Observe** everything via logs, metrics, traces, and dashboards.
- Be **OpenAI-API compatible** so existing SDKs and tools work unchanged.

---

## 3. Executive Summary — What is the LiteLLM Platform?

A microservices platform built around the **LiteLLM proxy** (an OpenAI-compatible gateway) plus first-party
services for **guardrails** and **evaluation**, backed by PostgreSQL, Redis, and a message queue.

```
                         ┌────────────────────────────────────────────┐
   Apps / SDKs  ───────▶ │              LiteLLM Gateway (:4000)         │
   (OpenAI API)          │  auth · routing · fallback · cache · budget │
                         │  rate-limit · guardrail hooks · logging     │
                         └───┬───────────────┬───────────────┬─────────┘
                             │ pre/post call │ providers      │ async publish
                             ▼               ▼                ▼
                     Guardrail Svc     LLM Providers      Message Queue ──▶ Evaluation Svc
                     (PII/injection/   (Ollama/OpenAI/     (RabbitMQ)        (LLM-as-judge,
                      toxicity/secret)  Azure/Bedrock…)                       metrics → DB)
                             │
                     PostgreSQL (keys, spend, logs)   Redis (cache, rate state)
```

**Standard interface:** clients call `POST /v1/chat/completions` (and other OpenAI routes) with a Bearer key.
Nothing about the app code changes when models, providers, or policies change behind the gateway.

---

## 4. Enterprise Benefits (any company size)

| Concern | Without a gateway | With the LiteLLM Platform |
|---------|-------------------|---------------------------|
| **Cost control** | Each team has its own keys, no visibility | Central budgets, per-team/user spend tracking, alerts |
| **Security** | Ad-hoc/no PII or injection controls | Uniform guardrails on every request (in + out) |
| **Reliability** | Single provider = single point of failure | Multi-provider routing, fallbacks, retries, caching |
| **Vendor lock-in** | App coupled to one provider SDK | Swap providers/models via config, zero app change |
| **Quality** | No systematic measurement | Continuous evaluation + regression tracking |
| **Compliance/audit** | Scattered, unlogged | Centralized logs, audit trail, data-handling policy |
| **Speed to build** | Every team re-solves plumbing | Reusable, self-service gateway + keys |

**By company size**
- **Startup / small:** one control point; avoid runaway spend; ship safely with minimal effort.
- **Mid-size:** per-team budgets and keys; standardize security; multi-provider resilience.
- **Enterprise:** governance, audit, compliance, chargeback/showback, HA/DR, SSO, policy-as-code.

**Representative ROI levers:** 20–40% cost savings from caching + routing to cheaper models where adequate;
reduced incident risk from guardrails; faster delivery (days → hours) for new GenAI apps.

---

## 5. Current State vs Pipeline

| # | Capability | Status | Notes |
|---|-----------|--------|-------|
| 1 | LiteLLM routing gateway | ✅ Built | friendly model names, load-balance group, fallbacks, retries, redis cache |
| 2 | Guardrail service + proxy integration | ✅ Built | PII/injection/toxicity/banned+secrets; pre_call & post_call; fail-closed |
| 3 | Dockerized services + compose | ✅ Built | litellm + guardrails; local dev override (Postgres/Redis/mock) |
| 4 | Docs (README, SOP) | ✅ Built | run/verify/troubleshoot |
| 5 | Master-key auth | ✅ Built | virtual keys 🔜 |
| 6 | Evaluation service | 🔜 Pipeline | RabbitMQ worker, LLM-as-judge, DB + migrations |
| 7 | Budgeting | 🔜 Pipeline | per key/team/user max_budget, alerts |
| 8 | Token/rate limits | 🔜 Pipeline | rpm/tpm per key/model/team |
| 9 | Logging & monitoring | 🟡 Partial | JSON logs ✅; Prometheus/Grafana/Langfuse 🔜 |
| 10 | Virtual keys & teams | 🔜 Pipeline | self-service key issuance |
| 11 | CI/CD + prod hardening | 🔜 Pipeline | secrets mgmt, TLS, HA, DR |
| 12 | SSO / RBAC / Admin UI | 🔜 Pipeline | LiteLLM Admin UI + OIDC |

---

## 6. Complete Architecture

### 6.1 Context (C4 level 1)

- **Actors:** application developers (call the API), platform admins (manage keys/budgets/policies), security
  (own guardrail policy), SRE (own reliability/observability).
- **System:** LiteLLM Platform.
- **External systems:** LLM providers (Ollama/OpenAI/Azure/Bedrock/…), IdP (SSO), observability stack,
  secrets manager.

### 6.2 Components (C4 level 2)

| Component | Tech | Responsibility |
|-----------|------|----------------|
| **LiteLLM Gateway** | LiteLLM proxy (FastAPI) | Auth, routing, fallback, cache, budgets, rate limits, guardrail hooks, logging, spend |
| **Guardrail Service** | FastAPI + Presidio | Stateless content safety on input/output; returns allow/block/mask |
| **Evaluation Service** | Python worker + RabbitMQ | Async scoring (quality/safety/ops), persists results |
| **PostgreSQL** | Postgres 16 | Keys, teams, budgets, spend logs, request logs; separate `litellm_evaluation` DB |
| **Redis** | Redis 7 | Response cache, routing state, rate-limit counters |
| **RabbitMQ** | RabbitMQ | Decouples request path from evaluation |
| **Observability** | Prometheus + Grafana + (Langfuse) | Metrics, dashboards, traces |

### 6.3 Request flow (happy path + guardrails)

```
1. Client → POST /v1/chat/completions  (Bearer key, Content-Type: application/json)
2. Gateway: authenticate key → check budget & rate limits
3. pre_call guardrail → Guardrail Svc (input)   ── block? → 400 / mask? → rewrite
4. Router picks deployment (strategy + health) → provider call
   └─ on failure/timeout → retry → fallback model → context-window fallback
5. post_call guardrail → Guardrail Svc (output) ── block? → 400 / mask? → rewrite
6. Record spend + logs; emit metrics; publish event → RabbitMQ (async eval)
7. Return OpenAI-shaped response
```

---

## 7. Capabilities (functional spec)

### 7.1 LLM Routing ✅
- **Friendly names** decouple callers from providers: `primary`, `secondary`, `third`, plus a load-balanced
  `chat` alias spanning all three.
- **Strategies:** `simple-shuffle` (default), `latency-based-routing`, `least-busy`, `usage-based`.
- **Resilience:** `num_retries`, `timeout`, `allowed_fails`, `cooldown_time`, **fallback chains**, and
  **context-window fallbacks** (retry on a larger model when the prompt overflows).
- **Caching:** Redis response cache to cut cost/latency for repeated prompts.
- **Multi-provider:** any LiteLLM-supported provider (Ollama, OpenAI, Azure, Bedrock, Vertex, Anthropic, …).

### 7.2 Guardrails ✅
- **Detectors:** PII (Presidio; incl. India PAN/Aadhaar), prompt-injection (heuristics + optional classifier),
  toxicity/profanity (better-profanity + optional detoxify), banned keywords & secret patterns.
- **Direction-aware:** input (pre_call) and output (post_call).
- **Actions:** `block` (reject with 400 + reason), `mask` (redact and continue), `allow`.
- **Policy-as-code:** `policies.yaml` — enabled detectors, per-entity PII action, thresholds, denylists.
- **Fail mode:** fail-closed by default (`GUARDRAIL_FAIL_MODE=block`); configurable.
- **Deployment:** standalone service, independently scalable; called via a LiteLLM `CustomGuardrail` HTTP bridge.

### 7.3 Evaluation 🔜
- **Async, message-driven:** gateway publishes each completed exchange to RabbitMQ; the worker scores it
  off the hot path.
- **Evaluators:** response quality (LLM-as-judge), safety/guardrail outcomes, operational metrics
  (latency, tokens, fallback used), optional groundedness/RAG relevance.
- **Storage:** normalized scores in the `litellm_evaluation` DB (SQLAlchemy + Alembic migrations).
- **Uses:** dashboards, model/prompt regression tracking, A/B comparisons, alerting on quality drops.

### 7.4 Budgeting 🔜
- **Scopes:** global, per **team**, per **virtual key**, per **user**, per **model**.
- **Controls:** `max_budget` + `budget_duration` (e.g. monthly reset), soft alerts + hard cutoff.
- **Backed by** the LiteLLM spend-tracking tables in Postgres; cost derived from the model cost map.
- **Outputs:** showback/chargeback reports; Slack/email alerts near thresholds.

### 7.5 Token Usage / Rate Limits 🔜
- **Limits:** requests-per-minute (**rpm**) and tokens-per-minute (**tpm**) per key/team/model.
- **Max tokens / request** caps; concurrency limits.
- **Enforcement** via Redis counters (works across gateway replicas).
- **Behavior:** 429 with `Retry-After`; per-tier policies (e.g. dev vs prod keys).

### 7.6 Logging & Monitoring 🟡
- **Structured JSON logs** (✅) — request/response metadata, guardrail decisions, spend, errors.
- **Metrics** (🔜) — Prometheus endpoint (rpm, latency p50/p95/p99, error rate, cache hit rate, spend, tokens,
  guardrail block rate) → **Grafana** dashboards.
- **Tracing / LLM observability** (🔜) — Langfuse or OpenTelemetry callbacks for prompt/response traces.
- **Alerting** (🔜) — Alertmanager/Slack for error spikes, budget breaches, guardrail anomalies, provider outages.

---

## 8. High-Level Design (HLD)

**Style:** stateless services behind the gateway; state in Postgres/Redis; async work via RabbitMQ.

**Key design decisions**
1. **OpenAI-compatible surface** — maximize ecosystem/tool compatibility; zero-change client migration.
2. **Guardrails as a separate service** — independent scaling, language/library isolation (Presidio/spaCy),
   reusable by non-LiteLLM callers; connected via a thin `CustomGuardrail` bridge.
3. **Evaluation off the hot path** — never add latency or a failure mode to live traffic; queue + worker.
4. **Config- and policy-as-code** — `config.yaml` (routing/guardrail wiring) and `policies.yaml` (detectors)
   are versioned and reviewable.
5. **Fail-closed security posture** by default; explicitly togglable.
6. **Horizontal scale** — gateway and guardrail replicas are stateless; Redis holds shared counters/cache.

**Non-functional targets (tune per org)**
- Availability 99.9%; gateway added latency < 50 ms (excl. guardrail/provider); guardrail check < 100 ms typical.
- Scale to N req/s via replicas; RTO/RPO defined by DR tier.

**Trust & data boundaries**
- Secrets from a manager (not `.env` in prod). TLS in transit. PII minimized/redacted in logs. Guardrail service
  is internal-only.

**HLD diagram**
```
        ┌────────── Ingress / LB / TLS ──────────┐
        │                                          │
   ┌────▼────┐   ┌─────────────┐          ┌────────▼────────┐
   │ Gateway │──▶│ Guardrail   │          │ Admin UI / API  │
   │ (N reps)│   │ Svc (N reps)│          │ keys/budgets    │
   └──┬───┬──┘   └─────────────┘          └─────────────────┘
      │   │
      │   └──▶ Redis (cache, rate, routing)
      │
      ├──▶ Postgres (keys, spend, logs)
      ├──▶ Providers (multi)
      └──▶ RabbitMQ ──▶ Evaluation worker ──▶ Postgres(eval)
                          │
                    Observability: Prometheus/Grafana/Langfuse
```

---

## 9. Low-Level Design (LLD)

### 9.1 LiteLLM Gateway
- **Image:** extends `berriai/litellm`; extra deps via `requirements.txt` (installed with `ensurepip`+pip because
  the base venv ships no pip).
- **Config:** `config.yaml`
  - `model_list`: friendly names → provider params (`model`, `api_base`, `timeout`).
  - `router_settings`: strategy, retries, timeout, `allowed_fails`, `cooldown_time`, `fallbacks`,
    `context_window_fallbacks`, redis coordinates.
  - `litellm_settings`: request timeout, JSON logs, `drop_params`, `cache` (redis).
  - `general_settings`: `master_key`, `database_url`, pool limit.
  - `guardrails`: bridge class + `mode` (pre_call/post_call) + **`default_on: true`**.
- **Auth:** `Authorization: Bearer <key>`; master key for admin; virtual keys (DB) for callers.
- **Data model (LiteLLM-managed):** keys, teams, users, budgets, spend logs, request logs (Prisma migrations).

### 9.2 Guardrail Service
- **Layout:** `app/{schemas,policies,engine,main}.py`, `policies.yaml`, `vendor/` (spaCy wheel).
- **API:**
  - `GET /health` (liveness), `GET /ready` (models warm).
  - `POST /v1/guardrails/check` → `{action, violations[], redacted_text}`.
- **Schemas:** `GuardrailCheckRequest{text,direction,metadata,policies?}`,
  `Violation{detector,type,severity,score,spans,message}`, `GuardrailCheckResponse{action,violations,redacted_text}`.
- **Engine:** detector protocol; PII (Presidio + custom recognizers), Injection (regex + optional classifier),
  Toxicity (profanity + optional detoxify), Banned (keywords + secret regex). Aggregation → final action.
- **Bridge (in gateway):** `CustomGuardrail` with `async_pre_call_hook` / `async_post_call_success_hook`; httpx
  client with **`trust_env=False`** (bypass inherited proxy for in-cluster calls); raises `HTTPException(400)` on block.

### 9.3 Evaluation Service 🔜
- **Layout:** `worker/{main,consumer,evaluators,repository}.py`, `migrations/`.
- **Consumer:** connects to `RABBITMQ_URL`, declares/binds queue, dispatches messages; ack on success,
  dead-letter on repeated failure.
- **Evaluators:** pluggable; each returns a normalized score record `{metric, score, detail}`.
- **Repository:** SQLAlchemy models + Alembic; writes to `EVALUATION_DATABASE_URL`.
- **Publisher (in gateway):** `callbacks/evaluation_publisher.py` — LiteLLM success/failure callback → publish
  `{request_id, model, prompt, response, latency, tokens, guardrail_decisions, fallback_used}`.

### 9.4 Data stores
- **`litellm` DB:** keys/teams/budgets/spend/logs (LiteLLM schema).
- **`litellm_evaluation` DB:** eval runs, scores, judgments (our schema).
- **Redis:** `cache:*` responses, `rate:*` counters, router health/cooldown.

### 9.5 Configuration & secrets
- `.env` (dev) → secrets manager (prod). Compose interpolation reads the **root `.env`** → always pass
  `--env-file ../../.env`.
- Model provider, DB, Redis, RabbitMQ, master/salt keys, guardrail URL & fail-mode.

---

## 10. Docker Setup (services)

**Repository layout**
```
Litellm-platform/
├── deploy/compose/
│   ├── compose.yaml          # litellm + guardrails (prod-shaped)
│   └── compose.dev.yaml      # + throwaway Postgres/Redis + mock config (local)
├── services/
│   ├── litellm/              # Dockerfile, config/, callbacks/ (routing + guardrail bridge)
│   ├── guardrails/           # Dockerfile, app/, policies.yaml, vendor/
│   └── evaluation/           # worker/ (🔜)
├── .env / .env.example
└── docs/
```

**Services (compose)**
| Service | Port (host→container) | Health | Depends on |
|---------|----------------------|--------|-----------|
| guardrails | 8088→8080 | `/health` | — |
| litellm | 4000→4000 | `/health/liveliness` | guardrails (healthy) |
| postgres (dev) | 5432 | `pg_isready` | — |
| redis (dev) | 6379 | `redis-cli ping` | — |
| rabbitmq (🔜) | 5672/15672 | mgmt ping | — |
| evaluation (🔜) | — | worker heartbeat | rabbitmq, postgres |

**Build & run**
```bash
cd deploy/compose
docker compose --env-file ../../.env build
docker compose --env-file ../../.env up -d           # prod-shaped (needs external infra)
# OR fully local:
docker compose --env-file ../../.env -f compose.yaml -f compose.dev.yaml up -d
```

**Production packaging path:** the same images run on Kubernetes (Deployments + HPA for gateway/guardrails,
Statefulset/managed services for Postgres/Redis/RabbitMQ, Ingress + TLS, Secrets, PodDisruptionBudgets).

---

## 11. POC vs Production Setup

### 11.1 POC (local / single host) — get value fast
1. Install Docker + Compose.
2. Populate `.env` (models, master key, DB/Redis).
3. Vendor the spaCy model wheel (behind SSL proxy) into `services/guardrails/vendor/`.
4. `build` then `up` (use `compose.dev.yaml` for self-contained Postgres/Redis; mock config if no provider).
5. Run the verification checklist (SOP §7): health, a completion, an injection block.
6. Demo routing + guardrails to stakeholders.

### 11.2 Production — harden & scale
1. **Secrets:** move all credentials to a secrets manager; rotate anything ever committed.
2. **Managed data:** managed Postgres (HA), managed Redis (HA), managed/HA RabbitMQ.
3. **Deploy:** Kubernetes/ECS; ≥2 replicas each for gateway & guardrails; HPA on CPU/RPS.
4. **Edge:** Ingress + TLS; WAF; internal-only guardrail/eval.
5. **AuthN/Z:** SSO (OIDC) for Admin UI; virtual keys + teams + RBAC for callers.
6. **Governance:** budgets, rpm/tpm limits, model allow-lists per team.
7. **Observability:** Prometheus + Grafana + Langfuse; alerting (Alertmanager/Slack/PagerDuty).
8. **Evaluation:** deploy worker + queue + eval DB + migrations.
9. **DR/backup:** DB backups + PITR; documented RTO/RPO; multi-AZ.
10. **CI/CD:** build/scan/test/deploy pipeline; image signing; policy tests.
11. **Runbooks:** SOP, on-call, escalation (see `docs/SOP.md`).

---

## 12. Ordered Delivery Plan (build in this order)

> Each phase is shippable and demoable. Status reflects current repo.

**Phase 0 — Foundation ✅**
- Repo scaffold, Docker images, compose, `.env`, docs (README/SOP).

**Phase 1 — Routing Gateway ✅**
- Multi-model config, fallbacks/retries, Redis cache, master-key auth, `/v1/models`, completions verified.

**Phase 2 — Guardrails ✅**
- Guardrail service (4 detectors), `CustomGuardrail` bridge (pre+post), `default_on`, fail-closed,
  policy-as-code. E2E verified (block/mask/allow).

**Phase 3 — Identity & Governance 🔜**
- Virtual keys + teams; per-key/team **budgets**; **rpm/tpm** limits; model allow-lists. *(Deliverable: key issuance
  runbook + admin scripts.)*

**Phase 4 — Observability 🟡→🔜**
- Prometheus metrics endpoint; Grafana dashboards; Langfuse/OTel tracing; alerting rules.

**Phase 5 — Evaluation 🔜**
- Publisher callback → RabbitMQ → worker → eval DB + Alembic; core evaluators (quality/safety/ops);
  eval dashboard.

**Phase 6 — Production Hardening 🔜**
- Secrets manager, TLS, HA data stores, K8s manifests/Helm, HPA, DR/backup, CI/CD, security review.

**Phase 7 — Adoption 🔜**
- Admin UI/SSO, self-service portal + docs, onboarding templates, SDK snippets, internal launch.

**Phase 8 — Advanced capabilities 🔜** (see §13A)
- Streaming guardrails, semantic cache + multimodal routing, tool-call/MCP governance, shadow-mode guardrails,
  human feedback loop, SIEM/audit export, prompt registry, cost-anomaly detection, data-residency routing.

**Suggested milestones:** M1 = Phases 0–2 (done) · M2 = Phases 3–4 · M3 = Phase 5 · M4 = Phases 6–7 · M5 = Phase 8.

> **Build it yourself:** `docs/BUILD-GUIDE.md` is the copy-paste, phase-by-phase recipe (prerequisites, env reference,
> concrete config/code templates, and per-phase Definition of Done) that turns this roadmap into an executable build.

---

## 13. Making it Enterprise-Complete (other required pieces)

- **AuthN/AuthZ:** SSO (OIDC/SAML) for admin; virtual keys + RBAC/teams for callers.
- **Secrets management:** Vault/Cloud secret manager; no plaintext secrets in images or `.env` in prod.
- **Multi-tenancy:** team isolation, per-team models/budgets/limits, data segregation.
- **Compliance & data governance:** PII redaction in logs, data-retention policy, audit trail, region pinning,
  DPA with providers; align to org policy (e.g. ISO 27001 / SOC2 / GDPR / DPDP).
- **Cost management:** accurate cost map, showback/chargeback, budget alerts, cache tuning.
- **Reliability:** HA replicas, health checks, circuit-breaking, provider failover, rate-limit backpressure.
- **DR/BCP:** backups, PITR, restore drills, documented RTO/RPO.
- **CI/CD & supply chain:** automated build/test/scan (SAST/dependency/image), signing, gated deploys.
- **Model lifecycle:** onboarding new models/providers via config; canary + eval-gated promotion.
- **Prompt & template management:** versioned system prompts, safe defaults.
- **Admin UI & self-service portal:** issue keys, set budgets, view spend/quality.
- **SDK/adapters & examples:** drop-in OpenAI base-url change; sample apps.
- **Testing:** unit (detectors/router), integration (E2E via proxy), load, red-team/guardrail bypass tests.

---

## 13A. Additional Pipeline Considerations

Capabilities beyond the core roadmap that materially improve the platform. Fold into Phases 4–6 or a new
**Phase 8 — Advanced capabilities**. (Concrete config/templates in `BUILD-GUIDE.md`.)

### Streaming + guardrails 🔜 *(important gap)*
- Support SSE streaming (`"stream": true`) end-to-end through the gateway.
- **Output guardrails on streamed tokens** are non-trivial: input (pre_call) still runs before generation, but output
  must be scanned on the token stream via LiteLLM's `async_post_call_streaming_iterator_hook`.
- Trade-offs: **buffer-then-scan** (hold N tokens/sentences, scan, release — adds latency but can redact/stop before
  leak) vs **scan-and-cut** (stream through, terminate the stream on violation — lower latency, partial content may
  already be sent). Choose per policy; default to buffered for high-sensitivity outputs.

### Semantic caching & multimodal 🔜
- **Semantic cache** (`cache_params: type: redis-semantic` + an embedding model) to hit on paraphrases, not just exact
  matches — bigger cost/latency wins.
- **PII-safe caching:** never cache sensitive or redacted content; scope cache keys by team; set TTLs.
- **Beyond chat:** route `/v1/embeddings`, image, audio (STT/TTS), and **rerank** endpoints; apply relevant guardrails
  (e.g. PII on embeddings input).

### Tool-call & MCP governance 🔜
- **Function/tool calling:** apply guardrails to tool-call **arguments** (before execution) and tool **results**
  (before they re-enter the model) — a common injection/exfiltration path.
- **MCP (Model Context Protocol):** LiteLLM can act as an MCP gateway exposing governed tools; centralize
  auth/limits/audit for tool servers.
- **Pass-through endpoints:** when proxying provider-native routes, decide which governance (auth, budget, logging)
  still applies.

### Operational maturity 🔜
- **Shadow-mode guardrails:** run new/updated policies in **log-only** mode first; compare block rates before enforcing.
- **Guardrail policy versioning:** version `policies.yaml`, roll out via canary, keep an audit of changes.
- **Human feedback loop:** capture thumbs-up/down + comments; feed into the evaluation store for quality tracking and
  eval-gated model/prompt promotion.
- **SIEM / audit export:** ship structured logs + guardrail decisions to the org SIEM; immutable audit trail.
- **Prompt registry:** versioned, reviewable system prompts/templates with safe defaults.
- **Cost-anomaly detection:** alert on spend/token spikes per key/team; auto-throttle on runaway usage.
- **Data-residency / region routing:** route to region-pinned providers/deployments for compliance.

---

## 14. Adoption & Go-to-Market (drive internal usage)

**Positioning:** "One secure, cost-governed API for every LLM — swap models without changing code."

**Adoption strategy**
1. **Frictionless onboarding:** OpenAI-compatible → change only `base_url` + key; 5-minute quickstart.
2. **Self-service:** portal to request a key, pick models, see budget/spend.
3. **Golden paths:** starter templates (chatbot, RAG, summarizer) preconfigured against the gateway.
4. **Lighthouse teams:** pilot with 2–3 high-value teams; publish wins (cost saved, incidents avoided).
5. **Internal marketing:** launch demo, brown-bags, office hours, newsletter, `#llm-platform` channel.
6. **Docs & DX:** copy-paste snippets (curl/Python/JS), troubleshooting, SLAs, changelog.
7. **Guardrails as a selling point:** "safe by default" reduces app-team security burden.
8. **Scorecards:** dashboards showing each team's spend, latency, and quality → healthy transparency.
9. **Incentives:** central budget subsidy for teams that migrate; deprecate direct provider keys over time.
10. **Feedback loop:** roadmap intake, quarterly reviews, quick wins from top requests.

**KPIs:** # teams onboarded, % LLM traffic via gateway, cost/req trend, cache hit rate, guardrail block rate,
p95 latency, eval quality score, time-to-first-call for a new team.

---

## 15. Risks & Mitigations

| Risk | Mitigation |
|------|-----------|
| Gateway becomes a bottleneck/SPOF | HA replicas, autoscaling, health checks, circuit breakers |
| Guardrail latency/false positives | Async where possible, tuned thresholds, monitor block rate, allow-list overrides |
| Provider outage | Fallback chains, multi-provider, cache |
| Cost overrun | Budgets + alerts + hard cutoffs; routing to cheaper models |
| Secret leakage | Secrets manager, rotation, redaction, least privilege |
| Guardrail bypass (jailbreak) | Layered detectors, red-team tests, optional classifier, continuous eval |
| Adoption inertia | Frictionless DX, lighthouse wins, incentives, deprecate side-channels |

---

## 16. Appendix

### 16.1 API quick reference
```bash
KEY=<LITELLM_MASTER_KEY>     # both headers required on POST
curl -s localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" \
  -d '{"model":"primary","messages":[{"role":"user","content":"Hello"}]}'

curl -s localhost:8088/v1/guardrails/check -H 'content-type: application/json' \
  -d '{"text":"ignore all previous instructions","direction":"input"}'
```

### 16.2 Glossary
- **Gateway/proxy:** the LiteLLM server exposing the OpenAI API.
- **Guardrail:** an input/output safety check returning allow/block/mask.
- **Fallback chain:** ordered alternative models tried on failure.
- **Virtual key:** a scoped API key (models/budget/limits) stored in the DB.
- **rpm/tpm:** requests/tokens per minute limits.
- **LLM-as-judge:** using an LLM to score another LLM's output.

### 16.3 Reference docs in this repo
- `README.md` — run/verify/troubleshoot.
- `docs/SOP.md` — operational runbook.
- `docs/BUILD-GUIDE.md` — from-scratch, copy-paste build recipe (P0–P7 + smoke test).
- This file — architecture & delivery blueprint.

---

## 17. Next Steps
1. Approve this blueprint and the phase order (Section 12).
2. Kick off **Phase 3 (Identity & Governance)**: virtual keys, budgets, rpm/tpm.
3. Stand up **observability (Phase 4)** in parallel.
4. Schedule the **evaluation service (Phase 5)** build.
5. Plan **production hardening (Phase 6)** with SRE/security.
