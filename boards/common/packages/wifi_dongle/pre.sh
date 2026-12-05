#!/bin/bash
# Install the Realtek USB WiFi firmware that Ubuntu jammy's linux-firmware
# (20220329) lacks but the 6.6 kernel's rtl8xxxu driver requests. The files are
# pinned in firmware/SHA256SUMS; see README.md for their source.

set -x
set -e

target=$1
script_dir="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

(cd $script_dir/firmware && sha256sum --check --strict SHA256SUMS)

sudo mkdir -p $target/usr/lib/firmware/rtlwifi
sudo install -m 0644 $script_dir/firmware/rtlwifi/*.bin $target/usr/lib/firmware/rtlwifi/
sudo mkdir -p $target/usr/share/doc/wifi_dongle
sudo install -m 0644 $script_dir/firmware/LICENCE.rtlwifi_firmware.txt \
	$script_dir/README.md $target/usr/share/doc/wifi_dongle/
