#!/usr/bin/env sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$script_dir/.." && pwd)

[ -f "$root/build.env" ] || cp "$root/build.env.example" "$root/build.env"
[ -f "$root/runtime/nonsecret.env" ] || cp "$root/runtime/nonsecret.env.example" "$root/runtime/nonsecret.env"
[ -f "$root/runtime/secrets.env" ] || cp "$root/runtime/secrets.env.example" "$root/runtime/secrets.env"
chmod 600 "$root/runtime/secrets.env"

echo "Build and runtime files are ready. Replace every placeholder in runtime/secrets.env."
