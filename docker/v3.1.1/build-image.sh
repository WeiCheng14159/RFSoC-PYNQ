#!/usr/bin/env bash
# Build one RFSoC-PYNQ v3.1.1 SD image, non-interactively, from the host.
#
#   docker/v3.1.1/build-image.sh <BOARD> [extra make args...]
#
# Starts the rfsoc-pynq-v3.1 container if needed (docker/v3.1.1/run.sh -d),
# sources Vivado/Vitis/PetaLinux 2024.1 inside it and runs `make BOARD=<BOARD>`.
# The log goes to ${BUILD_ROOT_HOST}/logs/<BOARD>.log; the image to images/.
set -euo pipefail

BOARD="${1:?usage: $0 <BOARD> [make args...]}"; shift
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${HERE}/../.." && pwd)"
CONTAINER_NAME="${CONTAINER_NAME:-rfsoc-pynq-v3.1}"
BUILD_ROOT_HOST="${BUILD_ROOT_HOST:-/home/wei/Ssd2T/rfsoc-v3.1}"

# The working tree must be on the v3.1.1 branch with its submodule in sync, or
# the image silently mixes versions.
if ! grep -q '^VERSION := 3.1.1$' "${REPO_ROOT}/Makefile"; then
    echo "ERROR: ${REPO_ROOT} is not checked out on the v3.1.1 branch" >&2
    exit 1
fi
git -C "${REPO_ROOT}" submodule update --init --recursive

CONTAINER_NAME="${CONTAINER_NAME}" BUILD_ROOT_HOST="${BUILD_ROOT_HOST}" "${HERE}/run.sh" -d

# AMD published no 2024.1 ZCU111 BSP; generate it on first use.
if [ "${BOARD}" = ZCU111 ] && [ ! -r "${REPO_ROOT}/boards/ZCU111/ZCU111.bsp" ]; then
    CONTAINER_NAME="${CONTAINER_NAME}" BUILD_ROOT_HOST="${BUILD_ROOT_HOST}" "${HERE}/build-zcu111-bsp.sh"
fi

mkdir -p "${BUILD_ROOT_HOST}/logs"
LOG="${BUILD_ROOT_HOST}/logs/${BOARD}.log"
echo "Building ${BOARD} v3.1.1 - log: ${LOG}"

# PetaLinux's settings.sh sets POSIXLY_CORRECT, which breaks some tools; the
# make itself is unaffected.
VITIS_INSTALL_ROOT="${VITIS_INSTALL_ROOT:-/home/wei/Ssd2T/Xilinx-2024.1}"
docker exec -i "${CONTAINER_NAME}" bash -l -s -- "${BOARD}" "${VITIS_INSTALL_ROOT}" "$@" <<'EOF' 2>&1 | tee "${LOG}"
set -eo pipefail
BOARD=$1; VITIS_INSTALL_ROOT=$2; shift 2
source /opt/Xilinx/Vivado/2024.1/settings64.sh
source "${VITIS_INSTALL_ROOT}/Vitis/2024.1/settings64.sh"
# The Vitis Embedded edition's settings64.sh only adds bin/; add the Arm and
# MicroBlaze cross compilers the way a full Vitis install's settings64.sh does.
G="${XILINX_VITIS}/gnu"
export PATH="${G}/microblaze/lin/bin:${G}/aarch32/lin/gcc-arm-linux-gnueabi/bin:${G}/aarch64/lin/aarch64-linux/bin:${PATH}"
source /opt/Xilinx/PetaLinux/2024.1/settings.sh >/dev/null
export PATH=/opt/qemu/bin:/opt/crosstool-ng/bin:/usr/sbin:/sbin:$PATH
cd /home/pynq/RFSoC-PYNQ
make BOARD="${BOARD}" "$@"
EOF
