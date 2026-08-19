# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause
#
# RFSoC-PYNQ v3.0.1 build orchestrator. Pair with Vivado/Vitis 2022.1,
# PetaLinux 2022.1, and QEMU 5.2.0 (see docker/v3.0.1/ for a known-good
# environment).

VERSION := 3.0.1
IMAGE := ${BOARD}-${VERSION}.img

# The per-board base/makefile ends its success message with `tput sgr0`, which
# exits non-zero when TERM is unset -- so a non-interactive build (e.g. a
# detached docker exec) fails *after* printing "Built base successfully!" with a
# valid base.bit already on disk. Give sub-makes a usable TERM.
export TERM ?= xterm

# sdbuild v3.x reads the prebuilt artifacts straight out of prebuilt/ via
# PYNQ_ROOTFS / PYNQ_SDIST, so these just have to land at the right names.
PREBUILT_ROOTFS_DST := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_rootfs.aarch64.tar.gz
PREBUILT_SDIST_DST  := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_sdist.tar.gz

# Source for the v3.0.1 tarballs. Override on the command line if your local
# copies live elsewhere, e.g. `make BOARD=ZCU208 PREBUILT_SRC_DIR=/path`.
PREBUILT_SRC_DIR    ?= /home/pynq/ZCU216-PYNQ/PYNQ_rootfs
PREBUILT_SDIST_SRC  := ${PREBUILT_SRC_DIR}/pynq-3.0.1.tar.gz
PREBUILT_ROOTFS_SRC := ${PREBUILT_SRC_DIR}/jammy.aarch64.3.0.1.tar.gz

BSP_DST             := ${CURDIR}/boards/${BOARD}/${BOARD}.bsp

# The board BSPs are committed as symlinks into the gitignored bsp/ directory,
# so test readability rather than $(wildcard): wildcard globs on the directory
# entry and happily matches a symlink whose target was never downloaded.
BSP_PRESENT         := $(shell test -r $(BSP_DST) && echo yes)
BSP_TARGET_PATH     := $(shell readlink $(BSP_DST) 2>/dev/null)
BASE_OVERLAY_PATH   := ${CURDIR}/boards/${BOARD}/base
BASE_OVERLAY        := ${BASE_OVERLAY_PATH}/base.bit

all: checkenv_rfsocpynq ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} ${BASE_OVERLAY} ${IMAGE}
	@echo ""
	@echo "  RFSoC-PYNQ v${VERSION} completed building image: ${IMAGE}"
	@echo ""

checkenv_rfsocpynq:
ifeq ($(BOARD),)
	$(error Please set board variable BOARD when calling this Makefile)
endif
# RFSoC2x2 is the one supported board that needs no BSP.
ifneq ($(BOARD),RFSoC2x2)
ifneq ($(BSP_PRESENT),yes)
	$(error $(BOARD) BSP not readable at $(BSP_DST) -> $(BSP_TARGET_PATH) - see README for download links)
endif
endif
ifeq ($(wildcard $(PREBUILT_SDIST_SRC)),)
	$(error PYNQ v3.0.1 sdist tarball not found at $(PREBUILT_SDIST_SRC))
endif
ifeq ($(wildcard $(PREBUILT_ROOTFS_SRC)),)
	$(error PYNQ v3.0.1 rootfs tarball not found at $(PREBUILT_ROOTFS_SRC))
endif

${PREBUILT_SDIST_DST}: ${PREBUILT_SDIST_SRC}
	@mkdir -p $(dir $@)
	ln -sf $< $@

${PREBUILT_ROOTFS_DST}: ${PREBUILT_ROOTFS_SRC}
	@mkdir -p $(dir $@)
	ln -sf $< $@

# Some boards ship a base design containing IP we cannot license -- ZCU208's
# base instantiates xxv_ethernet (10G/25G Ethernet Subsystem), and Vivado
# refuses write_bitstream without that entitlement even though synthesis and
# implementation both succeed. SKIP_BASE_OVERLAY=1 builds the image without a
# base overlay, the way ZCU216 (which has no base design at all) already does:
# PYNQ boots through the FPGA manager and the user supplies their own overlay.
# The pynq package globs for *.bit, so it simply installs no overlay.
SKIP_BASE_OVERLAY ?= 0

${BASE_OVERLAY}:
ifeq ($(SKIP_BASE_OVERLAY),1)
	@echo "Skipping ${BOARD} base overlay (SKIP_BASE_OVERLAY=1) - image will ship without base.bit"
else
ifneq ($(wildcard $(BASE_OVERLAY_PATH)),)
	$(MAKE) -C ${BASE_OVERLAY_PATH}
endif
endif

${IMAGE}:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD}
	mv ${CURDIR}/pynq/sdbuild/output/${BOARD}-${VERSION}.img ${IMAGE}

.PHONY: clean
clean:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD} clean
	rm -f ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} ${IMAGE}
