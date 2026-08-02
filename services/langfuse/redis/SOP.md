# Langfuse — Redis SOP

Operational runbook for the standalone Redis backing service. See [README.md](README.md) first if you haven't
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

# The container's own healthcheck (authenticated ping) run manually:
docker exec langfuse-redis sh -c 'redis-cli -a "$LANGFUSE_REDIS_PASSWORD" ping'
# expect: PONG

# Prove the healthcheck actually discriminates (optional sanity check):
docker exec langfuse-redis redis-cli -a wrong-password ping
# expect: "AUTH failed" / "WRONGPASS ..." — confirms auth is genuinely enforced, not silently open

# From outside the container (proves the published port works), if you have a local redis-cli:
redis-cli -h localhost -p ${LANGFUSE_VM_REDIS_PORT:-6379} -a <password> ping
```

## Logs

```bash
docker compose --env-file .env logs -f langfuse-redis
```

## Troubleshooting

| Symptom | Likely cause | Action |
|---|---|---|
| `docker compose up` fails immediately with a variable-not-set error | `.env` still has `REPLACE_ME` for `LANGFUSE_REDIS_PASSWORD` | Generate a real value: `openssl rand -hex 32`, put it in `.env`, retry. |
| `Bind for 0.0.0.0:6379 failed: port is already allocated` | Another Redis (or unrelated process) already on this host | Set `LANGFUSE_VM_REDIS_PORT` to a free port in `.env`, rerun `up -d`. Check what's using the port first — don't assume it's safe to stop (see the ClickHouse SOP's port-conflict story: it turned out to be the corporate VPN client). |
| `AUTH failed` when connecting | Wrong password, or password changed in `.env` after the container was already running | The password is applied via the `--requirepass` command-line arg **every time the container starts**, so unlike Postgres/ClickHouse, changing `.env` + `restart` (not just `down -v`) is enough to pick up a new password here — no data loss needed. |
| Langfuse's app layer (D2) can't reach this Redis instance | Firewall blocking the connection, or wrong host/port in D2's `REDIS_CONNECTION_STRING` | Confirm from the **app layer's host**: `redis-cli -h <this-host> -p 6379 -a <password> ping`. If that fails, it's network/firewall, not Redis. |

## Backup (basic — dev/test only, not a production DR plan)

Redis here is used purely as a queue/cache by Langfuse — it's not the system of record (Postgres/ClickHouse are).
Data loss here is generally recoverable by Langfuse re-processing, so a formal backup is usually unnecessary. If
you want one anyway:
```bash
docker exec langfuse-redis sh -c 'redis-cli -a "$LANGFUSE_REDIS_PASSWORD" SAVE'   # triggers an RDB snapshot
docker cp langfuse-redis:/data/dump.rdb ./langfuse-redis-backup.rdb
```

## Security notes

- This service's port is published on `0.0.0.0`, not loopback — **firewall this host** to known source IPs
  before bringing it up in any shared/VM environment (see the main WBS §6/§9).
- Never commit the real `.env` — only `.env.example` (placeholders) belongs in version control.
- Rotate `LANGFUSE_REDIS_PASSWORD` any time by editing `.env` and running `docker compose --env-file .env up -d`
  (recreates the container with the new `--requirepass` value — no volume wipe needed, unlike Postgres/ClickHouse).
