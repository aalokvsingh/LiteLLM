#!/usr/bin/env sh
set -eu

service_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
runtime_dir="$service_dir/runtime"
nonsecret_file="$runtime_dir/nonsecret.env"
secret_file="$runtime_dir/secrets.env"

mkdir -p "$runtime_dir"

if [ ! -f "$nonsecret_file" ]; then
  cp "$runtime_dir/nonsecret.env.example" "$nonsecret_file"
fi

if [ ! -f "$secret_file" ]; then
  umask 077
  password=$(openssl rand -hex 32)
  printf 'REDIS_PASSWORD=%s\n' "$password" > "$secret_file"
fi

chmod 600 "$secret_file"
printf 'Redis runtime configuration is ready in %s\n' "$runtime_dir"
