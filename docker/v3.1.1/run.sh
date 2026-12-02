#!/usr/bin/env bash
# Start (or attach to) the rfsoc-pynq-v3.1 container with every bind-mount the
# v3.1.1 sdbuild flow needs.
#
#   docker/v3.1.1/run.sh            # interactive shell
#   docker/v3.1.1/run.sh -d         # just make sure it is running (detached)
#
# Everything the build reads comes from this repo (boards/, bsp/, prebuilt/,
# overlays/) or from the Xilinx install; nothing outside the repo is mounted.
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-rfsoc-pynq-v3.1:latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rfsoc-pynq-v3.1}"

REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}"
XILINX_ROOT="${XILINX_ROOT:-/home/wei/Ssd2T/Xilinx}"
# Vitis 2024.1 (the "Vitis Embedded" install: vitis, xsct and the Arm/MicroBlaze
# compilers) has its own install root, so installing it never touched the
# Vivado 2024.1 tree above. Its settings64.sh hard-codes the install path, so
# it is mounted at that same path inside the container.
VITIS_INSTALL_ROOT="${VITIS_INSTALL_ROOT:-/home/wei/Ssd2T/Xilinx-2024.1}"
# Vivado node-locked licences live in the host's ~/.Xilinx; RFSoC parts are not
# covered by WebPACK, so base-overlay synthesis fails without this mount.
XILINX_LICENSE_DIR="${XILINX_LICENSE_DIR:-${HOME}/.Xilinx}"
# Project-local qemu / crosstool-ng installs that persist across containers.
# PYNQ v3.1 pins the same QEMU 5.2.0 as v2.7.0, so it shares that toolchain tree.
TOOLCHAIN_ROOT="${TOOLCHAIN_ROOT:-/home/wei/Ssd2T/rfsoc-v2.7/opt}"
# sdbuild's build/ and output/ trees and the bitbake download cache. A
# PetaLinux project is tens of GB per board, so these live on the big disk and
# are mounted over the repo's (empty) pynq/sdbuild/build and output dirs.
# PetaLinux bakes absolute paths into its projects: keep the container-side
# paths fixed or existing projects break.
BUILD_ROOT_HOST="${BUILD_ROOT_HOST:-/home/wei/Ssd2T/rfsoc-v3.1}"
# images/ in the repo is a symlink to this directory; mount it at the same path
# so the symlink resolves inside the container too.
IMAGES_HOST="$(readlink -f "${REPO_ROOT}/images" 2>/dev/null || true)"

mkdir -p "${BUILD_ROOT_HOST}/build" "${BUILD_ROOT_HOST}/output" \
         "${BUILD_ROOT_HOST}/shared-dl" \
         "${TOOLCHAIN_ROOT}/qemu" "${TOOLCHAIN_ROOT}/crosstool-ng"

DETACH=0
[ "${1:-}" = "-d" ] && DETACH=1

if ! docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
    IMAGES_MOUNT=()
    # bsp/ and prebuilt/ may hold symlinks to large files kept on another disk;
    # mount each target directory at the same path so the links resolve inside.
    LINK_MOUNTS=()
    for d in $(for f in "${REPO_ROOT}"/bsp/* "${REPO_ROOT}"/prebuilt/*; do
                   [ -L "$f" ] && dirname "$(readlink -f "$f")"
               done | sort -u); do
        case "$d" in "${REPO_ROOT}"/*) ;; *) LINK_MOUNTS+=(-v "${d}:${d}:ro") ;; esac
    done
    if [ -n "${IMAGES_HOST}" ] && [ "${IMAGES_HOST}" != "${REPO_ROOT}/images" ]; then
        mkdir -p "${IMAGES_HOST}"
        IMAGES_MOUNT=(-v "${IMAGES_HOST}:${IMAGES_HOST}")
    fi
    # --privileged + host net: sdbuild needs loop devices, binfmt_misc and
    # network access. --init: Vivado's launch_runs forks workers that are
    # reparented to PID 1; without a reaper they become zombies and
    # wait_on_runs blocks forever.
    docker run -d \
        --name "${CONTAINER_NAME}" \
        --hostname rfsoc-v3.1 \
        --add-host rfsoc-v3.1:127.0.0.1 \
        --init \
        --privileged \
        --net=host \
        -v "${REPO_ROOT}:/home/pynq/RFSoC-PYNQ" \
        -v "${XILINX_ROOT}:/opt/Xilinx" \
        -v "${VITIS_INSTALL_ROOT}:${VITIS_INSTALL_ROOT}:ro" \
        -v "${XILINX_LICENSE_DIR}:/home/pynq/.Xilinx" \
        -v "${TOOLCHAIN_ROOT}/qemu:/opt/qemu" \
        -v "${TOOLCHAIN_ROOT}/crosstool-ng:/opt/crosstool-ng" \
        -v "${BUILD_ROOT_HOST}/build:/home/pynq/RFSoC-PYNQ/pynq/sdbuild/build" \
        -v "${BUILD_ROOT_HOST}/output:/home/pynq/RFSoC-PYNQ/pynq/sdbuild/output" \
        -v "${BUILD_ROOT_HOST}/shared-dl:/home/pynq/shared-dl" \
        "${IMAGES_MOUNT[@]}" \
        "${LINK_MOUNTS[@]}" \
        -w /home/pynq \
        "${IMAGE_TAG}" sleep infinity >/dev/null
elif ! docker ps --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
    docker start "${CONTAINER_NAME}" >/dev/null
fi

# stage4 chroots into the aarch64 rootfs, which needs qemu binfmt_misc handlers
# on the host kernel. They are lost on every reboot, so (re)register each time.
"$(cd "$(dirname "$0")/.." && pwd)/register-binfmt.sh" "${CONTAINER_NAME}"

if [ "${DETACH}" = 0 ]; then
    exec docker exec -it "${CONTAINER_NAME}" /bin/bash -l
fi
