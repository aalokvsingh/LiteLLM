# Langfuse — Postgres SOP

Operational runbook for the standalone Postgres backing service. See [README.md](README.md) first if you haven't
set this up yet (what to put in `.env`, port-conflict notes).

## Start / Stop / Restart

```bash
docker compose --env-file .env up -d        # start (no build — plain pinned image)
docker compose --env-file .env down         # stop + remove container (data persists in the named volume)
docker compose --env-file .env restart      # restart in place
docker compose --env-file .env down -v      # stop AND delete all data — destructive, confirm before running
```

## Health checks

```bash
docker compose --env-file .env ps                                    # should show "healthy"

# The container's own healthcheck (pg_isready) run manually:
docker exec langfuse-postgres pg_isready \
  -U "$(grep LANGFUSE_DB_USER .env | cut -d= -f2)" \
  -d "$(grep LANGFUSE_DB_NAME .env | cut -d= -f2)"
# expect: accepting connections

# A real authenticated connection (proves credentials actually work, not just that the port is open):
docker exec -e PGPASSWORD="$(grep LANGFUSE_DB_PASSWORD .env | cut -d= -f2)" langfuse-postgres \
  psql -U "$(grep LANGFUSE_DB_USER .env | cut -d= -f2)" -d "$(grep LANGFUSE_DB_NAME .env | cut -d= -f2)" -c '\conninfo'

# From outside the container, if you have a local psql client (proves the published port works):
PGPASSWORD=<password> psql -h localhost -p ${LANGFUSE_VM_PG_PORT:-5432} -U langfuse -d langfuse -c '\conninfo'
```

## Logs

```bash
docker compose --env-file .env logs -f langfuse-postgres
```

## Troubleshooting

| Symptom | Likely cause | Action |
|---|---|---|
| `docker compose up` fails immediately with a variable-not-set error | `.env` still has `REPLACE_ME` for `LANGFUSE_DB_PASSWORD` | Generate a real value: `openssl rand -hex 32`, put it in `.env`, retry. |
| `Bind for 0.0.0.0:5432 failed: port is already allocated` | Another Postgres already on this host (common — this project's own dev Postgres, `postgres-db`, already uses `5432` on this machine) | Set `LANGFUSE_VM_PG_PORT=5433` (or any free port) in `.env`, rerun `up -d`. **Don't stop the other Postgres to free the port** unless you're certain nothing else depends on it. |
| Authentication fails after changing `.env` | `LANGFUSE_DB_USER`/`PASSWORD` are only applied on **first boot** (fresh volume) — editing `.env` afterward doesn't change an already-initialized database | Either use the original credentials or wipe the volume (`down -v`) to re-init with the new ones — **this deletes all data**. |
| Langfuse's app layer (D2) can't reach this Postgres instance | Firewall blocking the connection, or wrong host/port in D2's `DATABASE_URL` | Confirm from the **app layer's host**: `psql -h <this-host> -p 5432 -U langfuse -d langfuse`. If that fails, it's network/firewall, not Postgres. |

## Backup (basic — dev/test only, not a production DR plan)

```bash
# Logical dump (safe to run while the container is up)
docker exec -e PGPASSWORD="$(grep LANGFUSE_DB_PASSWORD .env | cut -d= -f2)" langfuse-postgres \
  pg_dump -U "$(grep LANGFUSE_DB_USER .env | cut -d= -f2)" -d "$(grep LANGFUSE_DB_NAME .env | cut -d= -f2)" \
  > langfuse-postgres-backup.sql

# Restore into a fresh instance
docker exec -i -e PGPASSWORD="$(grep LANGFUSE_DB_PASSWORD .env | cut -d= -f2)" langfuse-postgres \
  psql -U "$(grep LANGFUSE_DB_USER .env | cut -d= -f2)" -d "$(grep LANGFUSE_DB_NAME .env | cut -d= -f2)" \
  < langfuse-postgres-backup.sql
```

## Security notes

- This service's port is published on `0.0.0.0`, not loopback — **firewall this host** to known source IPs
  before bringing it up in any shared/VM environment (see the main WBS §6/§9).
- Never commit the real `.env` — only `.env.example` (placeholders) belongs in version control.
- Rotate `LANGFUSE_DB_PASSWORD` if it was ever shared insecurely — requires a fresh volume (`down -v`) since
  credentials are only applied on first boot, or use `ALTER USER ... WITH PASSWORD` if you'd rather not lose data.
