![pynq_logo](https://github.com/Xilinx/PYNQ/raw/master/logo.png)

This repository contains the source code and build scripts for the RFSoC-PYNQ base designs and SD card images for the **ZCU111, ZCU208, ZCU216 and RFSoC4x2**.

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

	AMD did not release a 2024.1 BSP for the ZCU111 (its own v3.1.1 ZCU111 image was built from an unpublished one), so this repository generates it: `docker/v3.1.1/build-zcu111-bsp.sh` writes `bsp/xilinx-zcu111-v2024.1.bsp` in about 15 minutes, and `build-image.sh ZCU111` runs it automatically when the BSP is missing. The scripts are in `boards/ZCU111/bsp-2024.1/`. Vivado 2024.1 builds a ZCU111 design with an empty PL and the processing system configured as in AMD's 2022.1 ZCU111 BSP design (its MIO, SERDES and peripheral register setup is identical; DDR differs only in two PHY values that Vivado 2024.1 also uses in AMD's own 2024.1 ZCU208 BSP), and PetaLinux 2024.1 packages it with the board settings of AMD's 2024.1 ZCU208/ZCU216 BSPs (`zcu111-zynqmp` machine and board device tree) plus the ZCU111's SD-FEC driver and library.

3. **Put the PYNQ prebuilt rootfs and sdist in `prebuilt/`:**

	```bash
	mkdir -p prebuilt
	wget https://download.amd.com/opendownload/pynq/jammy.aarch64.3.1.0.tar.gz -O prebuilt/jammy.aarch64.3.1.0.tar.gz
	wget https://download.amd.com/opendownload/pynq/pynq-3.1.tar.gz -O prebuilt/pynq-3.1.tar.gz
	```

4. **Build the container image once:** `docker/v3.1.1/build.sh`

5. **Build an image:**

	```bash
	docker/v3.1.1/build-image.sh <BOARD>       # ZCU111, ZCU208, ZCU216 or RFSoC4x2
	```

	This starts the `rfsoc-pynq-v3.1` container (`docker/v3.1.1/run.sh` gives an interactive shell in it), sources the 2024.1 tools and runs `make BOARD=<BOARD>`. The finished image is written to `images/<BOARD>-3.1.1.img`.
	The PetaLinux build trees (tens of GB per board), the bitbake download cache and the build logs live outside the repo, under `BUILD_ROOT_HOST` (default `/home/wei/Ssd2T/rfsoc-v3.1`). `images/` is meant to be a symlink to a large disk.

## USB WiFi dongles (`feat-wifi` branch)

This branch adds USB WiFi dongle support to the v3.1.1 images of all four boards. Plug the dongle into a USB port that runs in host mode. On the ZCU111, ZCU208 and ZCU216 the first USB controller is configured as a host, so use the board's USB 3.0 port (with an adapter if the connector does not take a USB-A plug). On the RFSoC4x2 use the port served by the second USB controller: the first controller is in device mode and carries the board's USB network/gadget link. Dongles that draw a lot of current work best behind a powered hub.

**What the image adds.** A kernel config fragment, `rfsoc-wifi.cfg`, sits in each board's `petalinux_bsp/meta-user/recipes-kernel/linux/linux-xlnx/` and is listed in that directory's `linux-xlnx_%.bbappend`. It builds the mainline Linux 6.6 drivers below as modules, and udev loads them when a dongle is plugged in. A `wifi_dongle` image package (`boards/common/packages/wifi_dongle`, linked from each board's `packages/`) adds four Realtek firmware files that Ubuntu 22.04's `linux-firmware` lacks, pinned by commit and SHA-256. It also installs `usb-modeswitch`, which switches dongles that first appear as a "driver CD" into WiFi mode.

**Supported chipsets.** These are the chipsets whose in-kernel drivers are built and whose firmware is in the image. The list comes from the drivers' USB ID tables and has not been tested on hardware dongle by dongle. Products often change chipset between hardware revisions, so go by the vendor:product ID that `lsusb` shows rather than the product name.

| Chipset | Driver | Example dongles |
| ------- | ------ | --------------- |
| Realtek RTL8811CU / RTL8821CU | `rtw88_8821cu` | TP-Link Archer T2U Nano/Plus, many "AC600" sticks |
| Realtek RTL8812BU / RTL8822BU | `rtw88_8822bu` | TP-Link Archer T3U / T4U v3, ASUS USB-AC53 Nano, D-Link DWA-181/182 |
| Realtek RTL8812CU / RTL8822CU | `rtw88_8822cu` | newer AC1200 sticks |
| Realtek RTL8723DU | `rtw88_8723du` | WiFi + Bluetooth nano sticks (WiFi only) |
| Realtek RTL8188EU(S), RTL8192EU, RTL8723AU/BU, RTL8188FU, RTL8192FU, RTL8710BU (RTL8188GU) | `rtl8xxxu` | TP-Link TL-WN725N v2/v3, TL-WN722N v2/v3, TL-WN823N v2/v3, cheap "150 Mbps" nano sticks |
| Realtek RTL8188CUS / RTL8192CU | `rtl8192cu` | Edimax EW-7811Un (v1), TP-Link TL-WN723N |
| Realtek RTL8187 | `rtl8187` | Alfa AWUS036H |
| MediaTek MT7601U | `mt7601u` | cheap 150 Mbps nano sticks |
| MediaTek MT7610U / MT7650U | `mt76x0u` | TP-Link Archer T2UH, ASUS USB-AC51, Edimax EW-7711UAC |
| MediaTek MT7612U | `mt76x2u` | Alfa AWUS036ACM, Netgear A6210, ASUS USB-AC55 |
| MediaTek MT7921AU | `mt7921u` | Netgear A8000, Alfa AWUS036AXML |
| MediaTek MT7663U | `mt7663u` | a few AC1200 sticks |
| Ralink RT2870 / RT3070 / RT3072 / RT5370 / RT5372 / RT5572 | `rt2800usb` | Alfa AWUS036NH, Panda PAU05/PAU06, RT5370 nano sticks |
| Ralink RT2571W / RT2573 / RT2671, RT2570 | `rt73usb`, `rt2500usb` | old 802.11g sticks |
| Atheros AR9271 / AR7010 | `ath9k_htc` | Alfa AWUS036NHA, TP-Link TL-WN722N v1, Netgear WNA1100 |
| Atheros AR9170 | `carl9170` | Netgear WNDA3100 v1 |
| Broadcom BCM43143 / 43236 / 43242 / 43569 / 4373 | `brcmfmac` | rare OEM dongles |
| ZyDAS ZD1211 / ZD1211B | `zd1211rw` | old 802.11g sticks |

**Not supported** (no driver in Linux 6.6; they would need out-of-tree modules, which these images do not build):

- Realtek RTL8812AU, RTL8811AU, RTL8821AU, RTL8814AU (Alfa AWUS036ACH, TP-Link Archer T4U v1/T9UH)
- Realtek RTL8852AU, RTL8852BU, RTL8832BU, RTL8852CU (most USB WiFi 6 sticks; `rtw89` has no USB support in 6.6)
- MediaTek MT7925U and newer WiFi 6E/7 sticks
- Realtek RTL8192DU and RTL8814BU

The rtl8xxxu option for untested devices is left off, because most of the IDs it adds belong to RTL8188CUS/RTL8192CU dongles that `rtl8192cu` already drives. A few rarer RTL8192CU-class IDs are therefore unbound.

**Check that the dongle is detected.** Open a root shell (a Jupyter terminal, or `ssh xilinx@<board>` followed by `sudo -i`) and run:

```bash
lsusb                       # the dongle's vendor:product ID
dmesg | tail -n 40          # driver and firmware messages
iw dev                      # should list wlan0
```

If there is no `wlan0`, look in `dmesg` for "firmware: failed to load", or for a `usb-storage` "CD-ROM" device that did not switch. The image uses classic interface names, so the first dongle is `wlan0`; a dongle that is unplugged and plugged back in may return as `wlan1`.

**Set the country first.** The radio starts in the restrictive world regulatory domain, in which many 5 GHz channels are passive, so 5 GHz networks may be missing or refuse to connect. Set your own country code each boot:

```bash
iw reg set US               # use your ISO country code
iw reg get
```

**Connect with PYNQ** (as root, for example from a Jupyter notebook):

```python
import os
from pynq.lib.wifi import Wifi

os.system('iw reg set US')                  # your country code
port = Wifi()                               # finds wlan0, else the first wl* interface
port.connect('MySSID', 'MyPassphrase', auto=False, force=True)
print(os.popen('ip -4 addr show ' + port.wifi_port).read())
```

`Wifi.connect()` writes `/etc/network/interfaces.d/wlan0` and runs `ifup`, which starts `wpa_supplicant` and DHCP. It handles WPA/WPA2-PSK and open networks. `auto=True` brings WiFi up at every boot, but if the dongle is then missing, the boot waits for the network and `networking.service` fails. `port.reset()` disconnects; it kills every `wpa_supplicant` and deletes `/etc/network/interfaces.d/wl*`.

**Connect without PYNQ.** The image manages networking with ifupdown (`/etc/network/interfaces.d/`). netplan, NetworkManager and systemd-networkd are not the configured path (`/etc/netplan` is empty and NetworkManager is not installed), so do not mix them with ifupdown. Do not unmask `wpa_supplicant.service`: ifupdown starts its own `wpa_supplicant` per interface. For WPA3-SAE, WPA-Enterprise or other setups that `pynq.lib.wifi` cannot express, write a `wpa_supplicant` configuration and point ifupdown at it:

```bash
cat > /etc/wpa_supplicant/wlan0.conf <<'EOF'
ctrl_interface=/run/wpa_supplicant
country=US
network={
    ssid="MySSID"
    psk="MyPassphrase"
    key_mgmt=WPA-PSK SAE
    ieee80211w=1
}
EOF
cat > /etc/network/interfaces.d/wlan0 <<'EOF'
iface wlan0 inet dhcp
    wpa-conf /etc/wpa_supplicant/wlan0.conf
    metric 600
EOF
ifup wlan0
iw dev wlan0 link; ip -4 addr show wlan0
```

`ifdown wlan0` disconnects. Add an `auto wlan0` line to the stanza to connect at boot. The `metric 600` line makes the wired `eth0` the preferred route when both are connected.

**Troubleshooting.** There is no `rfkill` tool in the image; a soft-blocked radio can be cleared by writing `0` to its `/sys/class/rfkill/rfkill*/soft` file. If a dongle is claimed by the wrong one of two drivers, blacklist the other in `/etc/modprobe.d/`.

## Base overlays

Bitstreams are build products, so they are not committed. Each build looks for `overlays/3.1.1/<BOARD>/base.{bit,hwh}` and copies it into `boards/<BOARD>/base/`; if it is missing, the build runs Vivado to make it (`make BOARD=<BOARD> base`) and files the result in `overlays/`. A bitstream built on another Vivado machine can simply be dropped into `overlays/3.1.1/<BOARD>/`. Pass `SKIP_BASE_OVERLAY=1` to build an image without the base overlay.

| Board | Base overlay at v3.1.1 |
| ----- | ---------------------------- |
| ZCU111 | none - no PYNQ base overlay exists for this board |
| ZCU208 | `boards/ZCU208/base`, but it needs a paid xxv_ethernet licence; built without it by default |
| ZCU216 | none - no PYNQ base overlay exists for this board |
| RFSoC4x2 | `boards/RFSoC4x2/base` (needs the free cmac_usplus licence) |

Boards without a base overlay boot through the FPGA manager; load your own design with `pynq.Overlay`.

To rebuild only a base overlay, source Vivado 2024.1 and run `make -C boards/<BOARD>/base`.

---
Copyright (C) 2022 Xilinx, Inc

Copyright (C) 2022-2025 Advanced Micro Devices, Inc

SPDX-License-Identifier: BSD-3-Clause
