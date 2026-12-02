![pynq_logo](https://github.com/Xilinx/PYNQ/raw/master/logo.png)

This repository contains the source code and build scripts for the RFSoC-PYNQ base designs and SD card images for the **ZCU111, ZCU208, ZCU216 and RFSoC4x2**, and builds PYNQ images for the **PYNQ-Z2** from the same branches.

**This branch (`image_v2.7.0`) builds PYNQ v2.7.0 images** with Vivado, Vitis and PetaLinux 2020.2.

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

1. **Install the Xilinx tools** (2020.2: Vivado, Vitis and PetaLinux) under one directory; the container mounts it at `/opt/Xilinx` (`XILINX_ROOT`, default `/home/wei/Ssd2T/Xilinx`). Vivado licences are read from the host's `~/.Xilinx`.

2. **Put the board support packages in `bsp/`.** Each `boards/<BOARD>/<BOARD>.bsp` is a committed symlink into `bsp/`:

	| Board | BSP file in `bsp/` | Download |
	| ----- | ------------------ | -------- |
	| ZCU111 | `xilinx-zcu111-v2020.2-final.bsp` | [link](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu111-v2020.2-final.bsp) |
	| ZCU208 | `xilinx-zcu208-v2020.2-final.bsp` | [link](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu208-v2020.2-final.bsp) |
	| ZCU216 | `xilinx-zcu216-v2020.2-final.bsp` | [link](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu216-v2020.2-final.bsp) |
	| RFSoC4x2 | `RFSoC4x2_2020_2.bsp` | [link](https://github.com/RealDigitalOrg/RFSoC4x2-BSP/raw/master/bsp_releases/RFSoC4x2_2020_2.bsp) |
	| Pynq-Z2 | none needed | - |

3. **Put the PYNQ prebuilt rootfs and sdist in `prebuilt/`:**

	```bash
	mkdir -p prebuilt
	wget https://bit.ly/pynq_aarch64_2_7 -O prebuilt/focal.aarch64.2.7.0_2021_11_17.tar.gz
	wget https://bit.ly/pynq_arm_2_7 -O prebuilt/focal.arm.2.7.0_2021_11_17.tar.gz      # PYNQ-Z2 (32-bit ARM) only
	wget https://github.com/Xilinx/PYNQ/releases/download/v2.7.0/pynq-2.7.0.tar.gz -O prebuilt/pynq-2.7.0.tar.gz
	```

4. **Build the container image once:** `docker/v2.7.0/build.sh`

5. **Build an image:**

	```bash
	docker/v2.7.0/build-image.sh <BOARD>       # ZCU111, ZCU208, ZCU216, RFSoC4x2 or Pynq-Z2
	```

	This starts the `rfsoc-pynq-v2.7` container (`docker/v2.7.0/run.sh` gives an interactive shell in it), sources the 2020.2 tools and runs `make BOARD=<BOARD>`. The finished image is written to `images/<BOARD>-2.7.0.img`.
	The PetaLinux build trees (tens of GB per board), the bitbake download cache and the build logs live outside the repo, under `BUILD_ROOT_HOST` (default `/home/wei/Ssd2T/rfsoc-v2.7`). `images/` is meant to be a symlink to a large disk.

## PYNQ-Z2

The PYNQ-Z2 is one of PYNQ's own boards, so it is built from the pynq submodule's `boards/Pynq-Z2` exactly as upstream PYNQ builds it: it needs no BSP (sdbuild generates one from the board's `petalinux_bsp/hardware_project` with Vivado), uses the 32-bit ARM rootfs above, and installs the official PYNQ sdist with its `base` and `logictools` overlays. Its base overlay store, `overlays/2.7.0/Pynq-Z2/`, is filled from that sdist on the first build.

## Base overlays

Bitstreams are build products, so they are not committed. Each build looks for `overlays/2.7.0/<BOARD>/base.{bit,hwh}` and copies it into `boards/<BOARD>/base/`; if it is missing, the build runs Vivado to make it (`make BOARD=<BOARD> base`) and files the result in `overlays/`. A bitstream built on another Vivado machine can simply be dropped into `overlays/2.7.0/<BOARD>/`. Pass `SKIP_BASE_OVERLAY=1` to build an image without the base overlay.

| Board | Base overlay at v2.7.0 |
| ----- | ---------------------------- |
| ZCU111 | none - no PYNQ base overlay exists for this board |
| ZCU208 | none - RFSoC-PYNQ has no 2020.2 base design for ZCU208 |
| ZCU216 | none - no PYNQ base overlay exists for this board |
| RFSoC4x2 | `boards/RFSoC4x2/base` (the 2020.2 design RFSoC-PYNQ shipped for v2.7) |
| Pynq-Z2 | the official PYNQ v2.7.0 `base` overlay, taken from the sdist |

Boards without a base overlay boot through the FPGA manager; load your own design with `pynq.Overlay`.

To rebuild only a base overlay, source Vivado 2020.2 and run `make -C boards/<BOARD>/base`.

---
Copyright (C) 2022 Xilinx, Inc

Copyright (C) 2022-2025 Advanced Micro Devices, Inc

SPDX-License-Identifier: BSD-3-Clause
