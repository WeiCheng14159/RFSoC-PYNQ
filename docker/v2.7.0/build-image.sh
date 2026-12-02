#!/usr/bin/env bash
# Build one RFSoC-PYNQ v2.7.0 SD image, non-interactively, from the host.
#
#   docker/v2.7.0/build-image.sh <BOARD> [extra make args...]
#
# Starts the rfsoc-pynq-v2.7 container if needed (docker/v2.7.0/run.sh -d),
# sources Vivado/Vitis/PetaLinux 2020.2 inside it and runs `make BOARD=<BOARD>`.
# The log goes to ${BUILD_ROOT_HOST}/logs/<BOARD>.log; the image to images/.
set -euo pipefail

BOARD="${1:?usage: $0 <BOARD> [make args...]}"; shift
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${HERE}/../.." && pwd)"
CONTAINER_NAME="${CONTAINER_NAME:-rfsoc-pynq-v2.7}"
BUILD_ROOT_HOST="${BUILD_ROOT_HOST:-/home/wei/Ssd2T/rfsoc-v2.7}"

# The working tree must be on the v2.7.0 branch with its submodule in sync, or
# the image silently mixes versions.
if ! grep -q '^VERSION := 2.7.0$' "${REPO_ROOT}/Makefile"; then
    echo "ERROR: ${REPO_ROOT} is not checked out on the v2.7.0 branch" >&2
    exit 1
fi
git -C "${REPO_ROOT}" submodule update --init --recursive

CONTAINER_NAME="${CONTAINER_NAME}" BUILD_ROOT_HOST="${BUILD_ROOT_HOST}" "${HERE}/run.sh" -d

mkdir -p "${BUILD_ROOT_HOST}/logs"
LOG="${BUILD_ROOT_HOST}/logs/${BOARD}.log"
echo "Building ${BOARD} v2.7.0 - log: ${LOG}"

# PetaLinux's settings.sh sets POSIXLY_CORRECT, which breaks some tools; the
# make itself is unaffected.
docker exec -i "${CONTAINER_NAME}" bash -l -s -- "${BOARD}" "$@" <<'EOF' 2>&1 | tee "${LOG}"
set -eo pipefail
BOARD=$1; shift
source /opt/Xilinx/Vitis/2020.2/settings64.sh
source /opt/Xilinx/PetaLinux/2020.2/settings.sh >/dev/null
export PATH=/opt/qemu/bin:/opt/crosstool-ng/bin:/usr/sbin:/sbin:$PATH
cd /home/pynq/RFSoC-PYNQ
make BOARD="${BOARD}" "$@"
EOF
