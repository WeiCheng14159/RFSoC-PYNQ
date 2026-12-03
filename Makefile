# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause
#
# RFSoC-PYNQ v3.1.1 build orchestrator. Pair with Vivado/Vitis 2024.1,
# PetaLinux 2024.1 and QEMU 5.2.0 (see the docker/v3.1.1/ container for a
# known-good environment).
#
#   docker/v3.1.1/build-image.sh <BOARD>     # one-shot, from the host
#   make BOARD=<BOARD>                       # inside the container

VERSION := 3.1.1

# Finished images go to images/ (gitignored). On the build host this is a
# symlink to the big disk -- each image is ~10 GB.
IMAGE_DIR ?= ${CURDIR}/images
IMAGE := ${IMAGE_DIR}/${BOARD}-${VERSION}.img

# The per-board base/makefile ends its success message with `tput sgr0`, which
# exits non-zero when TERM is unset. Give sub-makes a usable TERM.
export TERM ?= xterm

# sdbuild v3.x reads the prebuilt artifacts straight out of prebuilt/ via
# PYNQ_ROOTFS / PYNQ_SDIST, so these just have to land at the right names.
PREBUILT_ROOTFS_DST := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_rootfs.aarch64.tar.gz
PREBUILT_SDIST_DST  := ${CURDIR}/pynq/sdbuild/prebuilt/pynq_sdist.tar.gz

# The PYNQ prebuilt tarballs live in the gitignored prebuilt/ directory at the
# repo root (see README). Every version branch reads from the same directory.
# RFSoC-PYNQ v3.1.1 builds on the PYNQ v3.1 rootfs (3.1.0) and sdist.
PREBUILT_SRC_DIR    ?= ${CURDIR}/prebuilt
PREBUILT_SDIST_SRC  := ${PREBUILT_SRC_DIR}/pynq-3.1.tar.gz
PREBUILT_ROOTFS_SRC := ${PREBUILT_SRC_DIR}/jammy.aarch64.3.1.0.tar.gz

# The board BSPs are committed as symlinks into the gitignored bsp/ directory,
# so test readability rather than $(wildcard): wildcard matches a symlink whose
# target was never downloaded.
BSP_DST             := ${CURDIR}/boards/${BOARD}/${BOARD}.bsp
BSP_PRESENT         := $(shell test -r $(BSP_DST) && echo yes)
BSP_TARGET_PATH     := $(shell readlink $(BSP_DST) 2>/dev/null)

# Base overlays. Bitstreams are build products, not sources, so they are kept
# per version in the gitignored overlays/<VERSION>/<BOARD>/ store (built here
# with `make base`, or on another Vivado machine and copied in). Every image
# build first clears boards/<BOARD>/base/base.{bit,hwh} -- they are gitignored,
# so they survive branch switches and would otherwise leak one version's
# bitstream into another version's image -- then installs the store's copy.
BASE_OVERLAY_PATH   := ${CURDIR}/boards/${BOARD}/base
OVERLAY_STORE       := ${CURDIR}/overlays/${VERSION}/${BOARD}

# ZCU208's base design instantiates xxv_ethernet (10G/25G Ethernet MAC+PCS),
# which needs a paid licence: Vivado synthesises and implements it, then
# refuses write_bitstream. Without that licence ZCU208 is built with no base
# overlay (PYNQ boots through the FPGA manager; users load their own designs).
# With the licence, pass SKIP_BASE_OVERLAY=0 or drop base.bit into the store.
ifeq ($(BOARD),ZCU208)
SKIP_BASE_OVERLAY   ?= $(if $(wildcard $(OVERLAY_STORE)/base.bit),0,1)
endif
SKIP_BASE_OVERLAY   ?= 0

# PLL configs install through each board's own `tics` package in v3.x. Older
# builds merged them into the shared xrfclk package instead; clean any such
# leftovers so they cannot leak into an image.
XRFCLK_DIR          := ${CURDIR}/pynq/sdbuild/packages/xrfclk/package/xrfclk

all: checkenv_rfsocpynq prebuilt_links clean_tics install_base ${IMAGE}
	@echo ""
	@echo "  RFSoC-PYNQ v${VERSION} completed building image: ${IMAGE}"
	@echo ""

checkenv_rfsocpynq:
ifeq ($(BOARD),)
	$(error Please set board variable BOARD when calling this Makefile)
endif
ifneq ($(BSP_PRESENT),yes)
	$(error $(BOARD) BSP not readable at $(BSP_DST) -> $(BSP_TARGET_PATH) - see README for download links)
endif
ifeq ($(wildcard $(PREBUILT_SDIST_SRC)),)
	$(error PYNQ v3.1 sdist tarball not found at $(PREBUILT_SDIST_SRC))
endif
ifeq ($(wildcard $(PREBUILT_ROOTFS_SRC)),)
	$(error PYNQ v3.1 rootfs tarball not found at $(PREBUILT_ROOTFS_SRC))
endif

# Always relink: the links are shared by every version branch, and make's
# timestamp check would keep a link to another version's (newer) tarball.
.PHONY: prebuilt_links
prebuilt_links:
	@mkdir -p $(dir ${PREBUILT_ROOTFS_DST})
	ln -sfn ${PREBUILT_SDIST_SRC} ${PREBUILT_SDIST_DST}
	ln -sfn ${PREBUILT_ROOTFS_SRC} ${PREBUILT_ROOTFS_DST}

.PHONY: clean_tics
clean_tics:
	git -C ${CURDIR}/pynq clean -fdq -- sdbuild/packages/xrfclk/package/xrfclk

.PHONY: install_base
install_base:
# Gitignored leftovers (a .Xil dir, board_files) can make base/ exist on a
# version with no base design, so look for the design itself.
ifneq ($(wildcard $(BASE_OVERLAY_PATH)/makefile),)
	@if [ -d ${BASE_OVERLAY_PATH}/base ]; then \
	    echo "ERROR: Vivado project ${BASE_OVERLAY_PATH}/base would be copied into the image;" \
	         "run 'make -C ${BASE_OVERLAY_PATH} clean' first" >&2; exit 1; fi
	rm -f ${BASE_OVERLAY_PATH}/base.bit ${BASE_OVERLAY_PATH}/base.hwh
ifeq ($(SKIP_BASE_OVERLAY),1)
	@echo "Skipping ${BOARD} base overlay (SKIP_BASE_OVERLAY=1) - image ships without base.bit"
else
	@if [ ! -f ${OVERLAY_STORE}/base.bit ]; then $(MAKE) base; fi
	cp ${OVERLAY_STORE}/base.bit ${OVERLAY_STORE}/base.hwh ${BASE_OVERLAY_PATH}/
endif
else
	@echo "${BOARD} has no base overlay at v${VERSION}"
endif

# Build the base overlay in-tree with Vivado and file it in the overlay store.
# The Vivado project is then cleaned away: sdbuild copies the whole board
# directory into the image, so a leftover 1-2 GB project would ship in it.
.PHONY: base
base:
	$(MAKE) -C ${BASE_OVERLAY_PATH}
	mkdir -p ${OVERLAY_STORE}
	cp ${BASE_OVERLAY_PATH}/base.bit ${BASE_OVERLAY_PATH}/base.hwh ${OVERLAY_STORE}/
	$(MAKE) -C ${BASE_OVERLAY_PATH} clean

${IMAGE}:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD}
	@mkdir -p ${IMAGE_DIR}
	mv ${CURDIR}/pynq/sdbuild/output/${BOARD}-${VERSION}.img ${IMAGE}

pynqremote:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild pynqremote BOARDDIR=${CURDIR}/boards BOARDS=${BOARD}

.PHONY: clean
clean:
	$(MAKE) -C ${CURDIR}/pynq/sdbuild BOARDDIR=${CURDIR}/boards BOARDS=${BOARD} clean
	rm -f ${PREBUILT_SDIST_DST} ${PREBUILT_ROOTFS_DST} ${IMAGE}
