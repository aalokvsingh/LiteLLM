#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
user=$(sed -n 's/^POSTGRES_USER=//p' "$root/runtime/nonsecret.env" | head -n 1)
database=$(sed -n 's/^POSTGRES_DB=//p' "$root/runtime/nonsecret.env" | head -n 1)
password=$(sed -n 's/^POSTGRES_PASSWORD=//p' "$root/runtime/secrets.env" | head -n 1)

docker exec -it \
  -e "PGPASSWORD=$password" \
  litellm-postgres \
  psql -U "$user" -d "$database" "$@"

