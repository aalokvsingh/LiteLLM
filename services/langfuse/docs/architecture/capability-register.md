# Capability register

Last assessed: 2026-08-23 (LF-00)

| Capability | State | Evidence | Next action |
| --- | --- | --- | --- |
| Architecture and ownership boundary | READY FOR TEST | LF-00 decisions and target architecture | Architecture review |
| Folder-local delivery governance | READY FOR TEST | Nested `AGENTS.md` and `SKILL.md` | Validate in LF-01 |
| Reproducible web/worker image | ABSENT | No image definition or pin | LF-01 |
| Local application deployment | ABSENT | No application Compose file | LF-01 |
| External dependency contracts | PARTIAL | Responsibilities documented; endpoints/versions not selected | LF-01 validation |
| LiteLLM tracing | ABSENT | Method selected conditionally; no runtime config | LF-02 |
| Trace correlation | ABSENT | Required fields documented only | LF-03 |
| Payload privacy/redaction | PARTIAL | Default policy documented; no enforcement | LF-04 |
| Failure isolation | ABSENT | Required behavior documented only | LF-05 |
| AKS deployment | ABSENT | Target architecture only | LF-06 |
| Dashboards/cost analysis | ABSENT | Deferred | LF-07 |
| Tenant-aware observability | ABSENT | Deferred | LF-08 |
| Guardrail/evaluation correlation | ABSENT | Deferred | LF-09/LF-10 |
| Datasets/experiments/prompt management | ABSENT | Deferred | Later reviewed deliverables |

No capability is released. Architecture state does not prove runtime behavior.
