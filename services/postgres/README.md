# PostgreSQL service for LiteLLM

Standalone PostgreSQL service managed separately from LiteLLM. Both services join the private external Docker network `litellm-platform`.

## Connection details

| Client | Host | Port | User | Database | Password |
|---|---|---:|---|---|---|
| LiteLLM container | `postgres` | `5432` | `litellm` | `litellm` | `services/postgres/runtime/secrets.env` |
| Docker host tools | `127.0.0.1` | `5432` | `litellm` | `litellm` | same secret file |
| Other LAN machines | Not exposed | — | — | — | — |

The host port defaults to PostgreSQL's standard port, `5432`. PostgreSQL is bound to loopback and is not exposed to the LAN. Stop or reconfigure any other local PostgreSQL instance before starting this service.

## 1. Initialize

```bash
cd /home/alok/LiteLLM-Platform/services/postgres
./scripts/init.sh
```

This creates:

- `runtime/nonsecret.env` with the user, database, image, and host port;
- `runtime/secrets.env` with a randomly generated password and permission `600`;
- the private external Docker network `litellm-platform`.

Neither generated environment file should be committed.

## 2. Start PostgreSQL

```bash
./scripts/up.sh
docker compose --env-file runtime/nonsecret.env logs -f postgres
```

Check health:

```bash
docker inspect litellm-postgres --format '{{.State.Health.Status}}'
```

## 3. Connect

Connect using `psql` already installed inside the container:

```bash
./scripts/psql.sh
```

Useful commands inside `psql`:

```text
\conninfo   show current connection
\l          list databases
\du         list roles/users
\dt         list tables in current database
\q          quit
```

Connect from a host-installed `psql` client:

```bash
export PGPASSWORD="$(sed -n 's/^POSTGRES_PASSWORD=//p' runtime/secrets.env)"
psql -h 127.0.0.1 -p 5432 -U litellm -d litellm
unset PGPASSWORD
```

## 4. LiteLLM connection

Both Compose services use `litellm-platform`. Set this in `services/litellm/runtime/secrets.env` using the generated password:

```dotenv
DATABASE_URL=postgresql://litellm:URL_ENCODED_PASSWORD@postgres:5432/litellm
```

For the generated hexadecimal password, URL encoding is not required. Keep the OpenRouter and master-key values already present in that file.

The helper updates only `DATABASE_URL` and preserves the other LiteLLM secrets:

```bash
./scripts/configure-litellm.sh
```

Start PostgreSQL before LiteLLM:

```bash
cd /home/alok/LiteLLM-Platform/services/postgres
./scripts/up.sh

cd /home/alok/LiteLLM-Platform/services/litellm
./scripts/run.sh
./scripts/smoke-test.sh
```

The services are separate deployments; Compose `depends_on` cannot coordinate across them. LiteLLM retries/restarts while PostgreSQL is unavailable.

## 5. Create another database or role

Open the administrative session:

```bash
./scripts/psql.sh
```

Then run, replacing the example password:

```sql
CREATE ROLE another_app WITH LOGIN PASSWORD 'replace-with-a-strong-password';
CREATE DATABASE another_app OWNER another_app;
REVOKE ALL ON DATABASE another_app FROM PUBLIC;
```

Verify:

```text
\du
\l
```

Do not reuse the LiteLLM role/database for unrelated applications.

## 6. Backup

```bash
./scripts/backup.sh
```

Backups are written under `backups/` and ignored by Git. Copy them to protected external storage; a backup on the same machine is not disaster recovery.

Restore into an empty compatible database:

```bash
gzip -dc backups/litellm-TIMESTAMP.sql.gz | \
  docker exec -i litellm-postgres \
  psql -U litellm -d litellm
```

Test restore procedures periodically.

## 7. Stop and lifecycle

Stop without deleting data:

```bash
docker compose --env-file runtime/nonsecret.env down
```

The named volume keeps the database. This destructive command deletes it and must not be used unless data loss is intended:

```bash
docker compose --env-file runtime/nonsecret.env down --volumes
```

Before upgrades, create and verify a backup. Pin and test the PostgreSQL image version rather than following `latest`.
