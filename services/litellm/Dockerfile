# Build-time input only. CI should override this with a tested immutable digest.
ARG LITELLM_BASE_IMAGE=docker.litellm.ai/berriai/litellm:main-latest
FROM ${LITELLM_BASE_IMAGE}

ARG IMAGE_VERSION=dev
LABEL org.opencontainers.image.title="litellm-service" \
      org.opencontainers.image.description="Production-oriented LiteLLM gateway" \
      org.opencontainers.image.version="${IMAGE_VERSION}"

# Non-secret gateway behavior is versioned with the image. Secrets and
# environment-specific endpoints are injected only when the container starts.
COPY config.yaml /app/config.yaml

EXPOSE 4000

# The upstream image provides docker/prod_entrypoint.sh.
CMD ["--config", "/app/config.yaml", "--port", "4000", "--num_workers", "2"]

