![pynq_logo](https://github.com/Xilinx/PYNQ/raw/master/logo.png)

This repository contains the source code and build scripts for the RFSoC-PYNQ base design and SD card images. The design files in this repository are compatible with Xilinx Vivado 2024.1, and PYNQ v3.1 and later.  

Currently, the ZCU111, ZCU208, and RFSoC4x2 platforms are supported.

## Getting started

Visit the [RFSoC-PYNQ webpage](https://www.rfsoc-pynq.io/) for complete documentation on boards supported, features unique to RFSoC platforms and how to get support.


## Image rebuilding steps

For optional image rebuilding for any of the boards, you will need a Linux (Ubuntu 22.04) host machine, with Vivado and Petalinux 2024.1 installed. For more host setup instructions please see the PYNQ [sdbuild readme](https://github.com/Xilinx/PYNQ/tree/master/sdbuild).


1. Clone this repository
	
	```bash
	git clone --recursive https://github.com/Xilinx/RFSoC-PYNQ.git
	```

2. Copy the BSP (board support package) into the appropriate board folder.

	| Board  | BSP Link |
	| ------------- | ------------- |
	| RFSoC4x2  | [RFSoC4x2_2024.1.bsp](https://github.com/RealDigitalOrg/RFSoC4x2-BSP/raw/refs/heads/master/bsp_releases/RFSoC4x2_2024_1.bsp)  |
	| ZCU208  | [xilinx-zcu208-v2024.1.bsp](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu208-v2024.1-05230256.bsp)  |
	| ZCU111  | Link coming soon...  |

	For PYNQ v2.7.0 / Vivado + PetaLinux 2020.2 builds (`image_v2.7.0` branch), use the following BSPs instead (AMD login required):

	| Board  | BSP filename (v2020.2) | Download link |
	| ------ | ---------------------- | ------------- |
	| ZCU216 | `xilinx-zcu216-v2020.2-final.bsp` | [AMD download](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu216-v2020.2-final.bsp) |
	| ZCU208 | `xilinx-zcu208-v2020.2-final.bsp` | [AMD download](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu208-v2020.2-final.bsp) |
	| ZCU111 | `xilinx-zcu111-v2020.2-final.bsp` | [AMD download](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu111-v2020.2-final.bsp) |
	| RFSoC4x2 | `RFSoC4x2_2020_2.bsp` | [RealDigital GitHub](https://github.com/RealDigitalOrg/RFSoC4x2-BSP/raw/master/bsp_releases/RFSoC4x2_2020_2.bsp) |

	On the `image_v2.7.0` branch, BSP files are resolved via symlinks in each board directory.
	Place each downloaded BSP file in the `bsp/` directory at the repo root:

	```bash
	mkdir -p bsp
	cp xilinx-zcu208-v2020.2-final.bsp bsp/
	cp xilinx-zcu111-v2020.2-final.bsp bsp/
	cp RFSoC4x2_2020_2.bsp             bsp/
	# ZCU216 BSP is resolved via the ZCU216-PYNQ reference repo (see Makefile)
	```

3. To rebuild the SD card image, run

	```bash
	make BOARD=<BOARD>
	```

	For the `image_v2.7.0` branch, you also need to specify where the PYNQ v2.7.0
	prebuilt rootfs and sdist tarballs live (the `focal.aarch64.2.7.0_*.tar.gz` and
	`pynq-2.7.0.tar.gz` files from any of the v2.7 board repos):

	```bash
	make BOARD=<BOARD> PREBUILT_SRC_DIR=/path/to/PYNQ_rootfs
	```

	The build must be run inside the provided Docker container (see `docker/v2.7.0/`)
	with Vivado 2020.2, Vitis 2020.2, and PetaLinux 2020.2 sourced.

## Rebuilding the Base Overlay

To only rebuild the base overlay for a given board, make sure the Vivado tools are sourced and located on `$PATH`, then run

```
cd boards/<BOARD>/base
make
```

---
Copyright (C) 2022 Xilinx, Inc

Copyright (C) 2022-2025 Advanced Micro Devices, Inc

SPDX-License-Identifier: BSD-3-Clause

