# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause
#
# RFSoC-PYNQ v2.7.0 build orchestrator. Pair with Vivado/Vitis 2020.2,
# PetaLinux 2020.2, QEMU 5.2.0 static, and crosstool-ng 1.24.0 (see the
# docker/v2.7.0/ container for a known-good environment).

VERSION := 2.7.0
IMAGE := ${BOARD}-${VERSION}.img

# Where sdbuild expects the prebuilt PYNQ artifacts.
PREBUILT_ROOTFS_DST := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_rootfs.aarch64.tar.gz
PREBUILT_SDIST_DST  := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_sdist.tar.gz

# Source for the v2.7.0 tarballs. Override on the command line if your local
# copies live elsewhere, e.g. `make BOARD=ZCU216 PREBUILT_SRC_DIR=/path`.
PREBUILT_SRC_DIR    ?= /home/pynq/ZCU216-PYNQ/PYNQ_rootfs
PREBUILT_SDIST_SRC  := ${PREBUILT_SRC_DIR}/pynq-2.7.0.tar.gz
PREBUILT_ROOTFS_SRC := ${PREBUILT_SRC_DIR}/focal.aarch64.2.7.0_2021_11_17.tar.gz

BSP_DST             := ${CURDIR}/boards/${BOARD}/${BOARD}.bsp
BASE_OVERLAY_PATH   := ${CURDIR}/boards/${BOARD}/base
BASE_OVERLAY        := ${BASE_OVERLAY_PATH}/base.bit

# Per-board extra PLL configs (e.g. ZCU216's LMK04828 / LMX2594). If present,
# merged into the PYNQ xrfclk package before sdbuild runs.
TICS_DIR            := ${CURDIR}/boards/${BOARD}/tics
XRFCLK_DIR          := ${CURDIR}/pynq/sdbuild/packages/xrfclk/package/xrfclk

all: checkenv_rfsocpynq ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} merge_tics ${BASE_OVERLAY} ${IMAGE}
	@echo ""
	@echo "  RFSoC-PYNQ v${VERSION} completed building image: ${IMAGE}"
	@echo ""

checkenv_rfsocpynq:
ifeq ($(BOARD),)
	$(error Please set board variable BOARD when calling this Makefile)
endif
ifeq ($(wildcard $(BSP_DST)),)
	$(error Please place $(BOARD) BSP at $(BSP_DST) - see README for download links)
endif
ifeq ($(wildcard $(PREBUILT_SDIST_SRC)),)
	$(error PYNQ v2.7.0 sdist tarball not found at $(PREBUILT_SDIST_SRC))
endif
ifeq ($(wildcard $(PREBUILT_ROOTFS_SRC)),)
	$(error PYNQ v2.7.0 rootfs tarball not found at $(PREBUILT_ROOTFS_SRC))
endif

${PREBUILT_SDIST_DST}: ${PREBUILT_SDIST_SRC}
	@mkdir -p $(dir $@)
	ln -sf $< $@

${PREBUILT_ROOTFS_DST}: ${PREBUILT_ROOTFS_SRC}
	@mkdir -p $(dir $@)
	ln -sf $< $@

.PHONY: merge_tics
merge_tics:
	@if [ -d "${TICS_DIR}" ]; then \
	    echo "Merging ${BOARD} tics/ PLL configs into xrfclk package..."; \
	    cp -a ${TICS_DIR}/. ${XRFCLK_DIR}/; \
	fi

${BASE_OVERLAY}:
ifneq ($(wildcard $(BASE_OVERLAY_PATH)),)
	$(MAKE) -C ${BASE_OVERLAY_PATH}
endif

${IMAGE}:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD} \
		PREBUILT=${PREBUILT_ROOTFS_DST}
	mv ${CURDIR}/pynq/sdbuild/output/${BOARD}-${VERSION}.img ${IMAGE}

.PHONY: clean
clean:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD} clean
	rm -f ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} ${IMAGE}
