# wifi_dongle package

Image-side support for USB WiFi dongles. The kernel drivers themselves come
from the kernel config fragment
`boards/<BOARD>/petalinux_bsp/meta-user/recipes-kernel/linux/linux-xlnx/rfsoc-wifi.cfg`.

* `pre.sh` installs four Realtek firmware files into `/usr/lib/firmware/rtlwifi/`,
  and their licence into `/usr/share/doc/wifi_dongle/`. The rtl8xxxu driver
  needs these files for RTL8188FU (sold as RTL8188FTV), RTL8192FU and
  RTL8710BU/RTL8188GU sticks, and Ubuntu jammy's linux-firmware 20220329 does
  not ship them. The script checks `firmware/SHA256SUMS` before copying.
* `qemu.sh` installs `usb-modeswitch` and `usb-modeswitch-data` from the Ubuntu
  archive. Their udev rules switch dongles that first enumerate as a USB "driver
  CD" (for example Realtek `0bda:1a2b`) into WiFi mode.

## Firmware source

The files are byte-identical copies from the official linux-firmware repository,
https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git :
tag `20241210`, commit `b00a7f7e525095e5aae663945253fc8c709cc084`.

| File | SHA-256 |
| ---- | ------- |
| `rtlwifi/rtl8188fufw.bin` | `e6189d6d7032b83f0ed4284629c43db66262449a866f33fd329e611239f62e1f` |
| `rtlwifi/rtl8192fufw.bin` | `3001f8b50176ede76d0cde20c7c7ff84ebe12331049e65e1a1a768b1d45b74de` |
| `rtlwifi/rtl8710bufw_SMIC.bin` | `5601323d5840f81aae228545ef6a7285afefcc0979c286a296e3ec731d67177d` |
| `rtlwifi/rtl8710bufw_UMC.bin` | `ca3701b33c715136d818fd7fc95ef851c30f2fd9d5e265781094c7234fc7da01` |
| `LICENCE.rtlwifi_firmware.txt` | `a61351665b4f264f6c631364f85b907d8f8f41f8b369533ef4021765f9f3b62e` |

They are redistributable under `LICENCE.rtlwifi_firmware.txt` (see linux-firmware's
`WHENCE`). To update, fetch each file from
`https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/plain/<path>?id=<commit>`
and regenerate `SHA256SUMS` with `sha256sum rtlwifi/*.bin LICENCE.rtlwifi_firmware.txt`.

Every board lists `wifi_dongle` in its `.spec` STAGE4 packages. Each
`boards/<BOARD>/packages/wifi_dongle` is a relative symlink to this directory.
