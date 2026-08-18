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

# sdbuild's build/, output/ and the bitbake download cache are bind-mounted onto
# the 1.8T disk: the repo lives on / , which has no room for a PetaLinux project
# per board (tens of GB each), and this also leaves the v2.7.0 build tree in the
# repo untouched.
BUILD_ROOT_HOST="${BUILD_ROOT_HOST:-/home/wei/Ssd2T/rfsoc-v3.0}"
mkdir -p "${BUILD_ROOT_HOST}/build" "${BUILD_ROOT_HOST}/output" "${BUILD_ROOT_HOST}/shared-dl"

# Vivado node-locked licences live in the host's ~/.Xilinx. Without this mount
# the container gets a fresh empty ~/.Xilinx and every synth run dies with
# "A valid license was not found for feature 'Synthesis'" -- the RFSoC parts
# (e.g. xczu48dr) are not covered by WebPACK.
XILINX_LICENSE_DIR="${XILINX_LICENSE_DIR:-/home/wei/.Xilinx}"

# stage4 chroots into the aarch64 rootfs, which needs qemu binfmt_misc handlers
# on the host kernel. These do not survive a reboot, so re-register every time.
"$(cd "$(dirname "$0")" && pwd)/register-binfmt.sh"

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
# --init is essential, not cosmetic: Vivado's launch_runs forks worker processes
# that get reparented to PID 1 when they finish. A shell/sleep as PID 1 never
# reaps them, so they pile up as zombies and wait_on_runs blocks forever -- the
# build sits at 0% CPU indefinitely rather than failing. tini reaps them.
exec docker run -it \
    --name "${CONTAINER_NAME}" \
    --hostname rfsoc-v3.0 \
    --init \
    --privileged \
    --net=host \
    -v "${REPO_ROOT}:/home/pynq/RFSoC-PYNQ" \
    -v "${ZCU216_REF}:/home/pynq/ZCU216-PYNQ:ro" \
    -v "${XILINX_ROOT}:/opt/Xilinx" \
    -v "${XILINX_LICENSE_DIR}:/home/pynq/.Xilinx" \
    -v "${TOOLCHAIN_ROOT}/qemu:/opt/qemu" \
    -v "${TOOLCHAIN_ROOT}/crosstool-ng:/opt/crosstool-ng" \
    -v "${BUILD_ROOT_HOST}/build:/home/pynq/RFSoC-PYNQ/pynq/sdbuild/build" \
    -v "${BUILD_ROOT_HOST}/output:/home/pynq/RFSoC-PYNQ/pynq/sdbuild/output" \
    -v "${BUILD_ROOT_HOST}/shared-dl:/home/pynq/shared-dl" \
    -w /home/pynq \
    "${IMAGE_TAG}"
