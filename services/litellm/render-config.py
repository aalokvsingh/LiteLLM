#!/usr/bin/env python3
"""Render platform feature flags into a LiteLLM configuration safely."""

from __future__ import annotations

import copy
import os
import sys
from pathlib import Path

import yaml


TRUE_VALUES = {"1", "true", "yes", "on"}
FALSE_VALUES = {"0", "false", "no", "off"}


def feature_flag(name: str) -> bool:
    raw_value = os.getenv(name, "false").strip().lower()
    if raw_value in TRUE_VALUES:
        return True
    if raw_value in FALSE_VALUES:
        return False
    raise ValueError(f"{name} must be true or false; received {raw_value!r}")


def require_redis_configuration() -> None:
    missing = [name for name in ("REDIS_HOST", "REDIS_PORT", "REDIS_PASSWORD") if not os.getenv(name)]
    if missing:
        raise ValueError(f"Redis features are enabled but required configuration is missing: {', '.join(missing)}")

    port = os.environ["REDIS_PORT"]
    if not port.isdigit() or not 1 <= int(port) <= 65535:
        raise ValueError("REDIS_PORT must be an integer from 1 through 65535")


def render(source: Path, destination: Path) -> None:
    routing_enabled = feature_flag("FEATURE_REDIS_ROUTING_ENABLED")
    response_cache_enabled = feature_flag("FEATURE_RESPONSE_CACHE_ENABLED")
    auth_cache_enabled = feature_flag("FEATURE_REDIS_AUTH_CACHE_ENABLED")

    if routing_enabled or response_cache_enabled or auth_cache_enabled:
        require_redis_configuration()

    config = yaml.safe_load(source.read_text())
    if not isinstance(config, dict):
        raise ValueError("LiteLLM configuration root must be a mapping")

    router_settings = config.setdefault("router_settings", {})
    redis_router_keys = ("redis_host", "redis_port", "redis_password")
    if not routing_enabled:
        for key in redis_router_keys:
            router_settings.pop(key, None)

    litellm_settings = config.setdefault("litellm_settings", {})
    cache_template = copy.deepcopy(litellm_settings.pop("cache_params", {}))
    litellm_settings["enable_redis_auth_cache"] = auth_cache_enabled

    if response_cache_enabled or auth_cache_enabled:
        litellm_settings["cache"] = True
        if not response_cache_enabled:
            # LiteLLM requires its Redis cache client for shared auth caching.
            # An empty list prevents LLM responses from being cached.
            cache_template["supported_call_types"] = []
        litellm_settings["cache_params"] = cache_template
    else:
        litellm_settings["cache"] = False

    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(yaml.safe_dump(config, sort_keys=False))

    print(f"feature=redis_routing enabled={str(routing_enabled).lower()}", file=sys.stderr)
    print(f"feature=response_cache enabled={str(response_cache_enabled).lower()}", file=sys.stderr)
    print(f"feature=redis_auth_cache enabled={str(auth_cache_enabled).lower()}", file=sys.stderr)


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: render-config.py SOURCE DESTINATION", file=sys.stderr)
        return 64
    try:
        render(Path(sys.argv[1]), Path(sys.argv[2]))
    except (OSError, ValueError, yaml.YAMLError) as exc:
        print(f"LiteLLM configuration error: {exc}", file=sys.stderr)
        return 78
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
