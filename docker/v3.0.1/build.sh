#!/usr/bin/env bash
# Build the rfsoc-pynq-v3.0 container image.
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-rfsoc-pynq-v3.0:latest}"
DOCKERFILE_DIR="$(cd "$(dirname "$0")" && pwd)"

docker build \
    --build-arg UID="$(id -u)" \
    --build-arg GID="$(id -g)" \
    -t "${IMAGE_TAG}" \
    "${DOCKERFILE_DIR}"

echo
echo "Built ${IMAGE_TAG}. Launch with: ${DOCKERFILE_DIR}/run.sh"
