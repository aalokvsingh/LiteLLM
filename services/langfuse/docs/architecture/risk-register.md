# Risk register

Last assessed: 2026-08-23 (LF-00)

| ID | Risk | Likelihood | Impact | Treatment | Status |
| --- | --- | --- | --- | --- | --- |
| LF-R01 | Prompts, responses, secrets, or PII leave LiteLLM | Medium | Critical | Allowlist, client redaction, payload capture off | OPEN |
| LF-R02 | Langfuse outage affects LiteLLM or duplicates provider calls | Medium | Critical | Fail-open exporter, bounded retries/timeouts, call-count tests | OPEN |
| LF-R03 | Public stateful dependencies leak data | Medium | Critical | Private endpoints, TLS, network policy, no public ports | OPEN |
| LF-R04 | Unpinned image/chart changes behavior | Medium | High | Pin versions/digests; render and verify artifacts | OPEN |
| LF-R05 | Community chart/transitive images introduce supply-chain risk | Medium | High | Pin, scan, mirror, review, policy-validate | OPEN |
| LF-R06 | ClickHouse/object-storage loss removes trace evidence | Medium | High | Independent HA, retention, recovery and replay tests | OPEN |
| LF-R07 | Redis eviction loses queued ingestion work | Medium | High | `noeviction`, HA, queue/recovery monitoring | OPEN |
| LF-R08 | Migration failure causes outage or incompatibility | Medium | High | Version matrix, preflight, migration, tested rollback | OPEN |
| LF-R09 | Cross-project data leaks between tenants | Medium | Critical | Project/team strategy and access tests | OPEN |
| LF-R10 | Unbounded metadata causes cost/performance problems | Medium | High | Bounded allowlist and cardinality review | OPEN |
| LF-R11 | Default signup/admin access is exposed | Medium | Critical | Disable public signup; approved identity/private ingress | OPEN |
| LF-R12 | Azure service assumed S3-compatible without evidence | Medium | High | Use only documented/tested S3 compatibility | OPEN |
| LF-R13 | License-only features are silently relied upon | Medium | High | Record OSS/EE status before implementation | OPEN |

No risk is accepted or closed by LF-00.
