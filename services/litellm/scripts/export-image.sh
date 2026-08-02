#!/usr/bin/env sh
set -eu
image="${1:?usage: export-image.sh IMAGE [OUTPUT.tar.gz]}"
output="${2:-litellm-service.tar.gz}"
docker image inspect "$image" >/dev/null
docker save "$image" | gzip > "$output"
echo "Exported $image to $output"

