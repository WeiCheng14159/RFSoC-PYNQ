![](rfsocpynq_logo.png)

This repository contains the source code and build scripts for the RFSoC-PYNQ
base design and SD card images.

This branch (`feat-pynq-3.0.0`) targets **PYNQ v3.0.1** with **Vivado/Vitis
2022.1 and PetaLinux 2022.1**, and adds a **ZCU216** port that does not exist
upstream.

| Board | Upstream v3.0 | Base overlay | Notes |
| ----- | ------------- | ------------ | ----- |
| ZCU208   | yes | yes | |
| RFSoC4x2 | yes | yes | |
| ZCU111   | yes | yes | |
| RFSoC2x2 | yes | yes | needs no BSP |
| ZCU216   | **no — added here** | no | built through the FPGA manager |

## Prerequisites

### 1. Xilinx tools (2022.1)

| Tool | Required | Status on this machine |
| ---- | -------- | ---------------------- |
| Vivado 2022.1   | yes | installed |
| Vitis 2022.1    | yes | installed |
| PetaLinux 2022.1| yes | **not installed — see below** |

PetaLinux 2022.1 is a login-gated download from AMD and must be fetched
manually:

- <https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/embedded-design-tools/2022-1.html>
- File: `petalinux-v2022.1-04191534-installer.run` (~11 GB)

Install it to `/home/wei/Ssd2T/Xilinx/PetaLinux/2022.1` so the container's
`/opt/Xilinx` bind-mount picks it up:

```bash
mkdir -p /home/wei/Ssd2T/Xilinx/PetaLinux/2022.1
./petalinux-v2022.1-04191534-installer.run --dir /home/wei/Ssd2T/Xilinx/PetaLinux/2022.1
```

Do **not** run the installer as root, and run it inside the build container
(Ubuntu 20.04) rather than on the 24.04 host.

### 2. BSPs (2022.1)

Place each downloaded BSP in `bsp/` at the repo root (gitignored); the board
directories resolve them through symlinks.

| Board | BSP file | Source |
| ----- | -------- | ------ |
| ZCU208   | `xilinx-zcu208-v2022.1-04191534.bsp` | [AMD (login)](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu208-v2022.1-04191534.bsp) |
| ZCU111   | `xilinx-zcu111-v2022.1-04191534.bsp` | [AMD (login)](https://www.xilinx.com/member/forms/download/xef.html?filename=xilinx-zcu111-v2022.1-04191534.bsp) |
| ZCU216   | `xilinx-zcu216-v2022.1-04191534.bsp` | AMD (login), same download page |
| RFSoC4x2 | `RFSoC4x2_2022_1.bsp` | [RealDigital (public)](https://github.com/RealDigitalOrg/RFSoC4x2-BSP/raw/master/bsp_releases/RFSoC4x2_2022_1.bsp) |
| RFSoC2x2 | none needed | |

Then link them into place, e.g.:

```bash
ln -sf ../../bsp/xilinx-zcu208-v2022.1-04191534.bsp boards/ZCU208/ZCU208.bsp
```

### 3. Prebuilt PYNQ v3.0.1 artifacts

Both are already present at `/home/wei/git/ZCU216-PYNQ/PYNQ_rootfs/`:

- `jammy.aarch64.3.0.1.tar.gz`
- `pynq-3.0.1.tar.gz`

Otherwise fetch them from the [PYNQ boards page](http://www.pynq.io/boards.html).

## Building

```bash
docker/v3.0.1/build.sh    # build the container image (once)
docker/v3.0.1/run.sh      # shell into it
```

Then, inside the container:

```bash
source /opt/Xilinx/Vitis/2022.1/settings64.sh      # also adds Vivado
source /opt/Xilinx/PetaLinux/2022.1/settings.sh
export PATH=/opt/qemu/bin:$PATH

make BOARD=ZCU208 PREBUILT_SRC_DIR=/home/pynq/ZCU216-PYNQ/PYNQ_rootfs
```

Substitute `ZCU216` or `RFSoC4x2` for other boards. Build boards one at a time
— each PetaLinux project is large.

To rebuild only a base overlay (boards that have one):

```bash
cd boards/<BOARD>/base && make
```

---
Copyright (C) 2022 Xilinx, Inc

Copyright (C) 2022-2025 Advanced Micro Devices, Inc

SPDX-License-Identifier: BSD-3-Clause
