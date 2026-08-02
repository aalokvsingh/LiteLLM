#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
user=$(sed -n 's/^POSTGRES_USER=//p' "$root/runtime/nonsecret.env" | head -n 1)
database=$(sed -n 's/^POSTGRES_DB=//p' "$root/runtime/nonsecret.env" | head -n 1)
password=$(sed -n 's/^POSTGRES_PASSWORD=//p' "$root/runtime/secrets.env" | head -n 1)
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p "$root/backups"
output="$root/backups/${database}-${timestamp}.sql.gz"

docker exec -e "PGPASSWORD=$password" litellm-postgres \
  pg_dump -U "$user" -d "$database" --no-owner --no-acl | gzip > "$output"

echo "Backup written to $output"

