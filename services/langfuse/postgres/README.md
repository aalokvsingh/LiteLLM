# Langfuse — Postgres Backing Service

Standalone Postgres instance used by self-hosted Langfuse for transactional data (auth, users, orgs, projects,
prompts, config metadata). Part of the split-host Langfuse build —
see [docs/Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md) for the full picture. This
service runs **independently** of ClickHouse/Redis/MinIO (own compose project, own network, own volume) and is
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
| `LANGFUSE_DB_NAME` | The database the official Postgres image creates on first boot (unlike ClickHouse, there's no pre-existing "default" here — this name is freshly created). | Keep `langfuse` — clear, and matches what most Langfuse examples use. |
| `LANGFUSE_DB_USER` | The username Langfuse's app layer will authenticate as. | Keep `langfuse` — arbitrary label. **The only requirement: it must exactly match the `DATABASE_URL` user you set later in the Langfuse app layer (Deliverable D2).** |
| `LANGFUSE_DB_PASSWORD` | The password for that user. | **Must replace `REPLACE_ME` before starting** — generate a real one: `openssl rand -hex 32`. Same rule as above: whatever you generate here becomes part of `DATABASE_URL` in D2's `.env`. Save it the moment you generate it — there's no way to recover it later, only reset it. |
| `LANGFUSE_VM_PG_PORT` | Host port for Postgres. | ⚠️ **Don't leave this at the default `5432` if you already have another Postgres running on this host** (a very common conflict — e.g. this project's own local dev Postgres, `postgres-db`, already uses `5432` on this machine). Use `5433` instead, or check first: see "Port conflicts" below. |

**The one-sentence rule to remember:** whatever `USER`/`PASSWORD`/`DB` you set here, you will type the *exact same
three values* into the Langfuse app layer's own `.env` later (D2) — this service and the app that consumes it
must agree on all three.

## Port conflicts

Before starting, check if `5432` is already taken:
```powershell
Get-NetTCPConnection -LocalPort 5432 -ErrorAction SilentlyContinue
```
```bash
# or, cross-platform, via Docker itself:
docker ps --format "{{.Names}}\t{{.Ports}}" | grep 5432
```
If anything shows up, set `LANGFUSE_VM_PG_PORT=5433` (or any free port) in `.env` instead of killing whatever's
already using it — don't assume it's safe to stop (see the ClickHouse SOP's port-conflict story: it turned out to
be the corporate VPN client, not a stray process).

## Ports & network exposure

The port is published on `0.0.0.0` (not loopback-only) **on purpose** — this service is designed to run on a VM
and be reached over the network from wherever `langfuse-web`/`langfuse-worker` actually run. This means **you
must firewall this host** (security group / `ufw` / `iptables`) to only the specific source IP(s) that need
access — see the main WBS doc §6/§9 for the full risk writeup. Do this before bringing the service up, not after.

## More detail

- Day-to-day operation (start/stop/logs/troubleshooting): [SOP.md](SOP.md)
- The bigger picture (why split-host, what the other 3 services are, what comes next): the main
  [Langfuse-Standalone-WBS.md](../../../docs/Langfuse-Standalone-WBS.md)
