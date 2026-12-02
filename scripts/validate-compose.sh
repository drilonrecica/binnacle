#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE_FILE="$ROOT_DIR/packaging/docker/docker-compose.yml"

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  rendered="$(BINNACLE_SETUP_TOKEN=dummy docker compose -f "$COMPOSE_FILE" config)"
  grep -F 'image: ghcr.io/drilonrecica/binnacle:stable' <<<"$rendered" >/dev/null
  grep -F 'ghcr.io/wollomatic/socket-proxy:1.14.0@sha256:b9e5b7e320287ea329229c9cbe9c2f78492befe408c4510c6c76cd897696fa88' <<<"$rendered" >/dev/null
  binnacle_service="$(awk '/^  binnacle:/{inside=1; next} inside && /^  [a-zA-Z0-9_-]+:/{exit} inside{print}' <<<"$rendered")"
  if grep -F '/var/run/docker.sock' <<<"$binnacle_service" >/dev/null; then
    echo "Binnacle must not mount the raw Docker socket." >&2
    exit 1
  fi
  echo "Compose file is valid."
else
  echo "docker compose not available; skipping live validation."
fi
