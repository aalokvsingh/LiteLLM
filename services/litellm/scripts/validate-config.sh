#!/usr/bin/env sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
image=${1:-litellm-service:local}

docker image inspect "$image" >/dev/null
docker run --rm --entrypoint python "$image" -c '
from pathlib import Path
import yaml

config = yaml.safe_load(Path("/app/config.yaml").read_text())
models = config["model_list"]
aliases = [item["model_name"] for item in models]
expected_direct = {
    "nemotron-free": "openrouter/nvidia/nemotron-3-super-120b-a12b:free",
    "north-code-free": "openrouter/cohere/north-mini-code:free",
    "gemma-free": "openrouter/google/gemma-4-26b-a4b-it:free",
    "gpt-oss-free": "openrouter/openai/gpt-oss-20b:free",
}
assert aliases.count("chat-free") == 4
for alias, model in expected_direct.items():
    matches = [entry for entry in models if entry["model_name"] == alias]
    assert len(matches) == 1
    assert matches[0]["litellm_params"]["model"] == model
assert config["router_settings"]["routing_strategy"] == "simple-shuffle"
assert config["router_settings"]["num_retries"] == 2
assert config["litellm_settings"]["cache_params"]["type"] == "redis"
assert config["litellm_settings"]["cache_params"]["ttl"] == 600
assert config["litellm_settings"]["fallbacks"]
print("LiteLLM model, routing, fallback, retry, and Redis cache configuration validated.")
'
