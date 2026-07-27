# Langfuse — ClickHouse Backing Service

Standalone ClickHouse instance used by self-hosted Langfuse to store traces, observations, and scores (the
analytics/query engine behind the UI). Part of the split-host Langfuse build —
see [docs/Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md) for the full picture. This
service runs **independently** of Postgres/Redis/MinIO (own compose project, own network, own volume) and is
consumed only by the separate local Langfuse app layer (`langfuse-web`/`langfuse-worker`) over its published port.

## Quick start

```bash
cp .env.example .env
# edit .env — see "What to put in .env" below
docker compose --env-file .env up -d
docker compose --env-file .env ps       # wait for "healthy"
```

## What to put in `.env`

| Variable | What it actually is | Recommended value |
|---|---|---|
| `LANGFUSE_CLICKHOUSE_DB` | The database name the official ClickHouse image creates/grants on first boot. | **Keep `default`.** ClickHouse's built-in database always exists — no extra creation step, and it's what most ClickHouse/Langfuse examples use. This instance is dedicated solely to Langfuse (no other tenant), so there's no benefit to a custom-named database here. |
| `LANGFUSE_CLICKHOUSE_USER` | The username Langfuse's app layer will authenticate as. | Keep `clickhouse` (or rename to `langfuse` if you prefer resource-named-after-consumer style) — it's an arbitrary label. **The only requirement: it must exactly match the `CLICKHOUSE_USER` value you set later in the Langfuse app layer (Deliverable D2).** |
| `LANGFUSE_CLICKHOUSE_PASSWORD` | The password for that user. | **Must replace `REPLACE_ME` before starting** — generate a real one: `openssl rand -hex 32`. Same rule as above: whatever you generate here, you'll enter **again** as `CLICKHOUSE_PASSWORD` in D2's `.env`. Save it somewhere (password manager / secrets store) the moment you generate it — there's no way to recover it from the running container later, only reset it. |
| `LANGFUSE_VM_CH_HTTP_PORT` | Host port for ClickHouse's HTTP interface (used as `CLICKHOUSE_URL` by Langfuse). | `8123` (default) unless it clashes with something else on this host. |
| `LANGFUSE_VM_CH_TCP_PORT` | Host port for ClickHouse's native TCP protocol (used as `CLICKHOUSE_MIGRATION_URL` by Langfuse — migrations specifically need the native protocol, not HTTP). | `9000` (default) unless it clashes with something else on this host. |

**The one-sentence rule to remember:** whatever `USER`/`PASSWORD`/`DB` you set here, you will type the *exact same
three values* into the Langfuse app layer's own `.env` later (D2) — this service and the app that consumes it
must agree on all three.

## Ports & network exposure

Both ports are published on `0.0.0.0` (not loopback-only) **on purpose** — this service is designed to run on a
VM and be reached over the network from wherever `langfuse-web`/`langfuse-worker` actually run. This means
**you must firewall this host** (security group / `ufw` / `iptables`) to only the specific source IP(s) that need
access — see the main WBS doc §6/§9 for the full risk writeup. Do this before bringing the service up, not after.

## More detail

- Day-to-day operation (start/stop/logs/troubleshooting): [SOP.md](SOP.md)
- The bigger picture (why split-host, what the other 3 services are, what comes next): the main
  [Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md)
