#!/usr/bin/env bash
# Launch an interactive shell in the rfsoc-pynq-v3.0 container with all the
# bind-mounts the v3.0.1 sdbuild flow needs.
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-rfsoc-pynq-v3.0:latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rfsoc-pynq-v3.0}"

# Host paths. PetaLinux lives under /opt/Xilinx/PetaLinux on the host (reachable
# in the container via the /opt/Xilinx bind mount below). qemu and crosstool-ng
# are project-local toolchains that persist under TOOLCHAIN_ROOT.
REPO_ROOT="${REPO_ROOT:-/home/wei/git/RFSoC-PYNQ}"
ZCU216_REF="${ZCU216_REF:-/home/wei/git/ZCU216-PYNQ}"
XILINX_ROOT="${XILINX_ROOT:-/home/wei/Ssd2T/Xilinx}"
# v3.0.1's sdbuild pins the same QEMU 5.2.0 as v2.7.0, so reuse the toolchain
# tree that build already populated rather than rebuilding qemu from source.
TOOLCHAIN_ROOT="${TOOLCHAIN_ROOT:-/home/wei/Ssd2T/rfsoc-v2.7/opt}"

# Create persistence dirs on the host so /opt toolchains survive container removal.
mkdir -p "${TOOLCHAIN_ROOT}/qemu" "${TOOLCHAIN_ROOT}/crosstool-ng"

# If a container with this name already exists, exec into it instead of starting a new one.
if docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
    if ! docker ps --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
        docker start "${CONTAINER_NAME}" >/dev/null
    fi
    exec docker exec -it "${CONTAINER_NAME}" /bin/bash -l
fi

# --privileged + host net: sdbuild needs loop devices, binfmt-misc, and apt/wget access.
exec docker run -it \
    --name "${CONTAINER_NAME}" \
    --hostname rfsoc-v3.0 \
    --privileged \
    --net=host \
    -v "${REPO_ROOT}:/home/pynq/RFSoC-PYNQ" \
    -v "${ZCU216_REF}:/home/pynq/ZCU216-PYNQ:ro" \
    -v "${XILINX_ROOT}:/opt/Xilinx" \
    -v "${TOOLCHAIN_ROOT}/qemu:/opt/qemu" \
    -v "${TOOLCHAIN_ROOT}/crosstool-ng:/opt/crosstool-ng" \
    -w /home/pynq \
    "${IMAGE_TAG}"
