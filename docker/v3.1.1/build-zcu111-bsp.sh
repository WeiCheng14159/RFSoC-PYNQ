#!/usr/bin/env bash
# Generate bsp/xilinx-zcu111-v2024.1.bsp, the PetaLinux 2024.1 ZCU111 BSP that
# AMD never published, inside the rfsoc-pynq-v3.1 container.
#
#   docker/v3.1.1/build-zcu111-bsp.sh
#
# Vivado 2024.1 builds a PS-only ZCU111 design with AMD's PS configuration and
# exports it (boards/ZCU111/bsp-2024.1/make_xsa.tcl); PetaLinux 2024.1 then
# turns it into a BSP with the board settings of AMD's 2024.1 RFSoC BSPs
# (make_bsp.sh). Takes about 15 minutes. build-image.sh ZCU111 runs this
# automatically when the BSP is missing.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${HERE}/../.." && pwd)"
CONTAINER_NAME="${CONTAINER_NAME:-rfsoc-pynq-v3.1}"
BUILD_ROOT_HOST="${BUILD_ROOT_HOST:-/home/wei/Ssd2T/rfsoc-v3.1}"

CONTAINER_NAME="${CONTAINER_NAME}" BUILD_ROOT_HOST="${BUILD_ROOT_HOST}" "${HERE}/run.sh" -d

# petalinux-package bsp (2024.1) never sets a project root for "bsp" and so
# creates its log directory at /build; give the build user one.
docker exec -u root "${CONTAINER_NAME}" install -d -o pynq -g pynq /build

mkdir -p "${BUILD_ROOT_HOST}/logs"
LOG="${BUILD_ROOT_HOST}/logs/ZCU111-bsp.log"
echo "Generating the ZCU111 2024.1 BSP - log: ${LOG}"

docker exec -i "${CONTAINER_NAME}" bash -l -s <<'EOF' 2>&1 | tee "${LOG}"
set -eo pipefail
source /opt/Xilinx/Vivado/2024.1/settings64.sh
source /opt/Xilinx/PetaLinux/2024.1/settings.sh >/dev/null
REPO=/home/pynq/RFSoC-PYNQ
SRC=${REPO}/boards/ZCU111/bsp-2024.1
# sdbuild's build/ is on the big disk (mounted by run.sh).
WORK=${REPO}/pynq/sdbuild/build/zcu111-bsp-2024.1
rm -rf "${WORK}" && mkdir -p "${WORK}" && cd "${WORK}"
vivado -mode batch -nojournal -log "${WORK}/make_xsa.log" -source "${SRC}/make_xsa.tcl" -tclargs "${WORK}"
"${SRC}/make_bsp.sh" "${WORK}/outputs/zcu111.xsa" "${WORK}/plnx" "${REPO}/bsp/xilinx-zcu111-v2024.1.bsp"
EOF
