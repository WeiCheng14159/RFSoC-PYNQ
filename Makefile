# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause
#
# RFSoC-PYNQ v3.0.1 build orchestrator. Pair with Vivado/Vitis 2022.1,
# PetaLinux 2022.1, and QEMU 5.2.0 (see docker/v3.0.1/ for a known-good
# environment).

VERSION := 3.0.1
IMAGE := ${BOARD}-${VERSION}.img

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

${BASE_OVERLAY}:
ifneq ($(wildcard $(BASE_OVERLAY_PATH)),)
	$(MAKE) -C ${BASE_OVERLAY_PATH}
endif

${IMAGE}:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD}
	mv ${CURDIR}/pynq/sdbuild/output/${BOARD}-${VERSION}.img ${IMAGE}

.PHONY: clean
clean:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD} clean
	rm -f ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} ${IMAGE}
