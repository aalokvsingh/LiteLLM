# Shared platform Redis

Standalone authenticated Redis for LiteLLM and other local applications. Redis is restricted to transient state,
counters, routing coordination, locks, and caches; it must not be the only persistent system of record.

## Start

```bash
cd /home/alok/LiteLLM-Platform/services/redis
./scripts/init-local.sh
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env config
./scripts/up.sh
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env ps
```

The service uses a named volume and AOF persistence. The host port binds only to `127.0.0.1`; it is not exposed to
the LAN. Containers must join the external `litellm-platform` network to resolve the `redis` alias.

## Connections

Read the generated password without copying it into source control:

```bash
sed -n 's/^REDIS_PASSWORD=//p' runtime/secrets.env
```

Use these URL forms, replacing `<password>` with that value:

```text
Host application, LiteLLM database 0: redis://:<password>@127.0.0.1:6379/0
Container on litellm-platform, LiteLLM database 0: redis://:<password>@redis:6379/0
Other local application example: redis://:<password>@127.0.0.1:6379/1
```

Use a distinct database number and key prefix per application. Logical Redis databases are operational separation,
not a security boundary; deploy separate Redis instances when applications require independent credentials or hard
tenant isolation.

## Verify

```bash
docker exec platform-redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli ping'
docker exec platform-redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli INFO persistence'
```

An unauthenticated request must fail:

```bash
docker exec platform-redis redis-cli ping
```

## Stop and rollback

```bash
docker compose --env-file runtime/nonsecret.env --env-file runtime/secrets.env down
```

The named volume is retained. Do not add `--volumes` unless loss of all Redis state is explicitly intended.
