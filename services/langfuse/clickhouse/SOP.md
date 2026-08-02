# Langfuse — ClickHouse SOP

Operational runbook for the standalone ClickHouse backing service. See [README.md](README.md) first if you
haven't set this up yet (what to put in `.env`, port/network notes).

## Start / Stop / Restart

```bash
docker compose --env-file .env up -d        # start (builds nothing — plain pinned image)
docker compose --env-file .env down         # stop + remove container (data persists in the named volume)
docker compose --env-file .env restart      # restart in place
docker compose --env-file .env down -v      # stop AND delete all data — destructive, confirm before running
```

## Health checks

```bash
docker compose --env-file .env ps                                    # should show "healthy"

# The container's own healthcheck runs an authenticated query — you can run it manually too:
docker exec langfuse-clickhouse clickhouse-client \
  --user "$(grep LANGFUSE_CLICKHOUSE_USER .env | cut -d= -f2)" \
  --password "$(grep LANGFUSE_CLICKHOUSE_PASSWORD .env | cut -d= -f2)" \
  --query 'SELECT 1'
# expect: 1

# From outside the container (proves the published port actually works):
curl -s http://localhost:${LANGFUSE_VM_CH_HTTP_PORT:-8123}/ping     # expect: Ok.
```

## Logs

```bash
docker compose --env-file .env logs -f langfuse-clickhouse
```

## Troubleshooting

| Symptom | Likely cause | Action |
|---|---|---|
| `docker compose up` fails immediately with a variable-not-set error | `.env` still has `REPLACE_ME` for `LANGFUSE_CLICKHOUSE_PASSWORD` | Generate a real value: `openssl rand -hex 32`, put it in `.env`, retry. |
| Healthcheck fails with an auth error | `LANGFUSE_CLICKHOUSE_USER`/`PASSWORD` in `.env` don't match what the container actually booted with | These values are only applied on **first boot** (fresh volume). If you changed `.env` after the volume already existed, the old credentials are still active. Either use the old values or wipe the volume (`down -v`) to re-init with the new ones — **this deletes all data**. |
| Port already in use (`bind: address already in use`) | `LANGFUSE_VM_CH_HTTP_PORT`/`_TCP_PORT` clash with something else on this host | Change the port in `.env`, rerun `up -d`. |
| Langfuse's app layer (D2) can't reach this ClickHouse instance | Firewall blocking the connection, or wrong host/port in D2's `.env` | Confirm from the **app layer's host**: `curl http://<this-host>:8123/ping`. If that fails, it's network/firewall, not ClickHouse. |
| Subtle data or timestamp inconsistencies later | Timezone mismatch between this ClickHouse and the Postgres service | Both must run with `TZ=UTC` — already set in this `compose.yaml`; don't remove it. |

## Backup (basic — dev/test only, not a production DR plan)

```bash
# Export a table (repeat per table, or script a loop over SHOW TABLES)
docker exec langfuse-clickhouse clickhouse-client \
  --user "$(grep LANGFUSE_CLICKHOUSE_USER .env | cut -d= -f2)" \
  --password "$(grep LANGFUSE_CLICKHOUSE_PASSWORD .env | cut -d= -f2)" \
  --query "SELECT * FROM default.<table_name> FORMAT Native" > backup_<table_name>.native

# Or simply back up the whole named volume (container must be stopped for consistency):
docker compose --env-file .env stop
docker run --rm -v langfuse-clickhouse_langfuse_clickhouse_data:/data -v "$(pwd)":/backup \
  alpine tar czf /backup/clickhouse-data-backup.tar.gz -C /data .
docker compose --env-file .env start
```

## Security notes

- This service's ports are published on `0.0.0.0`, not loopback — **firewall this host** to known source IPs
  before bringing it up in any shared/VM environment (see the main WBS §6/§9).
- Never commit the real `.env` — only `.env.example` (placeholders) belongs in version control.
- Rotate `LANGFUSE_CLICKHOUSE_PASSWORD` if it was ever shared insecurely (chat, email, etc.) — requires a
  fresh volume (`down -v`) since credentials are only applied on first boot, or use ClickHouse's own
  `ALTER USER` if you'd rather not lose data.
