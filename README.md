![pynq_logo](https://github.com/Xilinx/PYNQ/raw/master/logo.png)

This repository contains the source code and build scripts for the RFSoC-PYNQ base designs and SD card images for the **ZCU111, ZCU208, ZCU216 and RFSoC4x2**, and builds PYNQ images for the **PYNQ-Z2** from the same branches.

**This branch (`image_v3.1.1`) builds PYNQ v3.1 (RFSoC-PYNQ v3.1.1) images** with Vivado, Vitis and PetaLinux 2024.1.

## Getting started

Visit the [RFSoC-PYNQ webpage](https://www.rfsoc-pynq.io/) for complete documentation on boards supported, features unique to RFSoC platforms and how to get support.

## Image versions

Each PYNQ release is built from its own branch of this repository, inside its own container:

| PYNQ image | Branch | Xilinx tools | Container |
| ---------- | ------ | ------------ | --------- |
| v2.7.0 | `image_v2.7.0` | 2020.2 | `docker/v2.7.0` (Ubuntu 20.04) |
| v3.0.1 | `image_v3.0.1` | 2022.1 | `docker/v3.0.1` (Ubuntu 20.04) |
| v3.1.1 | `image_v3.1.1` | 2024.1 | `docker/v3.1.1` (Ubuntu 22.04) |

Switch versions with `git checkout <branch> && git submodule update --init --recursive`.
Everything a build reads comes from this repository (the gitignored `bsp/`, `prebuilt/` and `overlays/` directories hold the large binaries) or from the Xilinx install. Files in `bsp/` and `prebuilt/` may be symlinks to another disk: `run.sh` mounts their target directories into the container at the same path when it creates it (remove the container to pick up new targets).

## Image rebuilding steps

1. **Install the Xilinx tools** (2024.1: Vivado, Vitis and PetaLinux) under one directory; the container mounts it at `/opt/Xilinx` (`XILINX_ROOT`, default `/home/wei/Ssd2T/Xilinx`). Vivado licences are read from the host's `~/.Xilinx`.

	Vitis 2024.1 can be a separate install: the *Vitis Embedded* edition (`Vitis_Embedded_Lin_2024.1_0522_2023.tar.gz`, about 6 GB) is enough. `run.sh` mounts its root (`VITIS_INSTALL_ROOT`, default `/home/wei/Ssd2T/Xilinx-2024.1`) at the same path inside the container, because its `settings64.sh` hard-codes the install path.

2. **Put the board support packages in `bsp/`.** Each `boards/<BOARD>/<BOARD>.bsp` is a committed symlink into `bsp/`:

	| Board | BSP file in `bsp/` | Download |
	| ----- | ------------------ | -------- |
	| ZCU111 | `xilinx-zcu111-v2024.1.bsp` | generated - see below |
	| ZCU208 | `xilinx-zcu208-v2024.1-05230256.bsp` | [link](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu208-v2024.1-05230256.bsp) |
	| ZCU216 | `xilinx-zcu216-v2024.1-05230256.bsp` | [link](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu216-v2024.1-05230256.bsp) |
	| RFSoC4x2 | `RFSoC4x2_2024_1.bsp` | [link](https://github.com/RealDigitalOrg/RFSoC4x2-BSP/raw/refs/heads/master/bsp_releases/RFSoC4x2_2024_1.bsp) |
	| Pynq-Z2 | none needed | - |

	AMD did not release a 2024.1 BSP for the ZCU111 (its own v3.1.1 ZCU111 image was built from an unpublished one), so this repository generates it: `docker/v3.1.1/build-zcu111-bsp.sh` writes `bsp/xilinx-zcu111-v2024.1.bsp` in about 15 minutes, and `build-image.sh ZCU111` runs it automatically when the BSP is missing. The scripts are in `boards/ZCU111/bsp-2024.1/`. Vivado 2024.1 builds a ZCU111 design with an empty PL and the processing system configured as in AMD's 2022.1 ZCU111 BSP design (its MIO, SERDES and peripheral register setup is identical; DDR differs only in two PHY values that Vivado 2024.1 also uses in AMD's own 2024.1 ZCU208 BSP), and PetaLinux 2024.1 packages it with the board settings of AMD's 2024.1 ZCU208/ZCU216 BSPs (`zcu111-zynqmp` machine and board device tree) plus the ZCU111's SD-FEC driver and library.

3. **Put the PYNQ prebuilt rootfs and sdist in `prebuilt/`:**

	```bash
	mkdir -p prebuilt
	wget https://download.amd.com/opendownload/pynq/jammy.aarch64.3.1.0.tar.gz -O prebuilt/jammy.aarch64.3.1.0.tar.gz
	wget https://download.amd.com/opendownload/pynq/jammy.arm.3.1.0.tar.gz -O prebuilt/jammy.arm.3.1.0.tar.gz      # PYNQ-Z2 (32-bit ARM) only
	wget https://download.amd.com/opendownload/pynq/pynq-3.1.tar.gz -O prebuilt/pynq-3.1.tar.gz
	```

4. **Build the container image once:** `docker/v3.1.1/build.sh`

5. **Build an image:**

	```bash
	docker/v3.1.1/build-image.sh <BOARD>       # ZCU111, ZCU208, ZCU216, RFSoC4x2 or Pynq-Z2
	```

	This starts the `rfsoc-pynq-v3.1` container (`docker/v3.1.1/run.sh` gives an interactive shell in it), sources the 2024.1 tools and runs `make BOARD=<BOARD>`. The finished image is written to `images/<BOARD>-3.1.1.img`.
	The PetaLinux build trees (tens of GB per board), the bitbake download cache and the build logs live outside the repo, under `BUILD_ROOT_HOST` (default `/home/wei/Ssd2T/rfsoc-v3.1`). `images/` is meant to be a symlink to a large disk.

## PYNQ-Z2

The PYNQ-Z2 is one of PYNQ's own boards, so it is built from the pynq submodule's `boards/Pynq-Z2` exactly as upstream PYNQ builds it: it needs no BSP (sdbuild generates one from the board's `petalinux_bsp/hardware_project` with Vivado), uses the 32-bit ARM rootfs above, and installs the official PYNQ sdist with its `base` and `logictools` overlays. Its base overlay store, `overlays/3.1.1/Pynq-Z2/`, is filled from that sdist on the first build.

## Base overlays

Bitstreams are build products, so they are not committed. Each build looks for `overlays/3.1.1/<BOARD>/base.{bit,hwh}` and copies it into `boards/<BOARD>/base/`; if it is missing, the build runs Vivado to make it (`make BOARD=<BOARD> base`) and files the result in `overlays/`. A bitstream built on another Vivado machine can simply be dropped into `overlays/3.1.1/<BOARD>/`. Pass `SKIP_BASE_OVERLAY=1` to build an image without the base overlay.

| Board | Base overlay at v3.1.1 |
| ----- | ---------------------------- |
| ZCU111 | none - no PYNQ base overlay exists for this board |
| ZCU208 | `boards/ZCU208/base`, but it needs a paid xxv_ethernet licence; built without it by default |
| ZCU216 | none - no PYNQ base overlay exists for this board |
| RFSoC4x2 | `boards/RFSoC4x2/base` (needs the free cmac_usplus licence) |
| Pynq-Z2 | the official PYNQ v3.1 `base` overlay, taken from the sdist |

Boards without a base overlay boot through the FPGA manager; load your own design with `pynq.Overlay`.

To rebuild only a base overlay, source Vivado 2024.1 and run `make -C boards/<BOARD>/base`.

---
Copyright (C) 2022 Xilinx, Inc

Copyright (C) 2022-2025 Advanced Micro Devices, Inc

SPDX-License-Identifier: BSD-3-Clause
