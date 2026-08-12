# Stable LiteLLM v1.93.1, pinned to the signed multi-platform release digest.
# Deliberate upgrades must update this value, Compose, build.env.example, and
# the LLM-01 release record together.
ARG LITELLM_BASE_IMAGE=ghcr.io/berriai/litellm:v1.93.1@sha256:caee7ffd8ae5ff84d4d37610a1871367eb037d5349ace155b2f9fd9e44cb5e1f
FROM ${LITELLM_BASE_IMAGE}

ARG IMAGE_VERSION=dev
ARG LITELLM_VERSION=1.93.1
LABEL org.opencontainers.image.title="litellm-service" \
      org.opencontainers.image.description="Production-oriented LiteLLM gateway" \
      org.opencontainers.image.version="${IMAGE_VERSION}" \
      org.opencontainers.image.vendor="LiteLLM Platform" \
      io.litellm.platform.litellm.version="${LITELLM_VERSION}"

# Non-secret gateway behavior is versioned with the image. Secrets and
# environment-specific endpoints are injected only when the container starts.
COPY config.yaml /app/config.yaml
COPY docker-entrypoint.sh /app/platform/docker-entrypoint.sh
COPY render-config.py /app/platform/render-config.py

EXPOSE 4000

# Keep one image-owned startup contract for Docker, Compose, and Kubernetes.
# The wrapper validates LITELLM_WORKERS and delegates to the upstream image's
# entrypoint, preserving upstream initialization and optional ddtrace support.
ENTRYPOINT ["/app/platform/docker-entrypoint.sh"]
CMD ["--config", "/tmp/litellm-config.yaml", "--port", "4000"]
