# Langfuse — Redis Backing Service

Standalone Redis instance used by self-hosted Langfuse for queue/cache operations (job queues for the worker,
caching). Part of the split-host Langfuse build —
see [docs/Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md) for the full picture. This
service runs **independently** of Postgres/ClickHouse/MinIO (own compose project, own network, own volume) and is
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
| `LANGFUSE_REDIS_PASSWORD` | The password required to connect (`requirepass`). Unlike the other 3 services, Redis has no separate username/database concept here — just one password. | **Must replace `REPLACE_ME` before starting** — generate a real one: `openssl rand -hex 32`. Whatever you generate here becomes part of `REDIS_CONNECTION_STRING` in the Langfuse app layer's `.env` later (D2) — this service and the app that consumes it must agree on it. Save it the moment you generate it. |
| `LANGFUSE_VM_REDIS_PORT` | Host port for Redis. | `6379` (default) unless it clashes with something else on this host — check first (see "Port conflicts" below); this project already runs a couple of other Redis containers, though none currently publish `6379` to the host. |

**The one-sentence rule to remember:** whatever password you set here, you will type the *exact same value* into
the Langfuse app layer's own `.env` later (D2) — this service and the app that consumes it must agree on it.

## Port conflicts

Before starting, check if `6379` is already taken:
```powershell
Get-NetTCPConnection -LocalPort 6379 -ErrorAction SilentlyContinue
```
```bash
docker ps --format "{{.Names}}\t{{.Ports}}" | grep 6379
```
If anything shows up, set `LANGFUSE_VM_REDIS_PORT` to a free port in `.env` instead of stopping whatever's already
using it — don't assume it's safe to kill (see the ClickHouse SOP's port-conflict story for why).

## Ports & network exposure

The port is published on `0.0.0.0` (not loopback-only) **on purpose** — this service is designed to run on a VM
and be reached over the network from wherever `langfuse-web`/`langfuse-worker` actually run. This means **you
must firewall this host** (security group / `ufw` / `iptables`) to only the specific source IP(s) that need
access — see the main WBS doc §6/§9 for the full risk writeup. Do this before bringing the service up, not after.

## More detail

- Day-to-day operation (start/stop/logs/troubleshooting): [SOP.md](SOP.md)
- The bigger picture (why split-host, what the other 3 services are, what comes next): the main
  [Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md)
