#!/bin/bash
# Package a PetaLinux 2024.1 ZCU111 BSP from the XSA that make_xsa.tcl writes.
#
#   make_bsp.sh <zcu111.xsa> <work dir> <output .bsp>
#
# AMD never published a 2024.1 ZCU111 BSP. This one is a plain PetaLinux 2024.1
# zynqMP project, with the board settings that AMD's 2024.1 RFSoC BSPs
# (ZCU208/ZCU216) add on top of the template, and the ZCU111 specifics that
# AMD's 2022.1 ZCU111 BSP carried (SD-FEC driver and library).
# Needs PetaLinux 2024.1's settings.sh to be sourced.
set -euo pipefail
XSA=$(realpath "$1"); WORK=$(realpath "$2"); OUT=$(realpath -m "$3")
NAME=xilinx-zcu111-2024.1

mkdir -p "${WORK}"; cd "${WORK}"
rm -rf "${NAME}"
petalinux-create project --template zynqMP --name "${NAME}"
cd "${NAME}"
petalinux-config --get-hw-description "${XSA}" --silentconfig

# Set KEY=VALUE in a Kconfig file, replacing "KEY=..." or "# KEY is not set".
setcfg() {
    local f=$1 k=$2 v=$3
    if grep -qE "^(# )?${k}([= ]|$)" "$f"; then
        sed -i -E "s|^(# )?${k}([= ].*)?$|${k}=${v//|/\\|}|" "$f"
    else
        echo "${k}=${v}" >> "$f"
    fi
}

# Board identity, as in AMD's 2024.1 ZCU208/ZCU216 BSPs.
C=project-spec/configs/config
setcfg $C CONFIG_SUBSYSTEM_MACHINE_NAME '"AUTO"'
setcfg $C CONFIG_SUBSYSTEM_UBOOT_CONFIG_TARGET '"AUTO"'
setcfg $C CONFIG_SUBSYSTEM_LINUX_CONFIG_TARGET '"AUTO"'
setcfg $C CONFIG_YOCTO_MACHINE_NAME '"xilinx-zcu111"'
setcfg $C CONFIG_YOCTO_INCLUDE_MACHINE_NAME '"zcu111-zynqmp"'
setcfg $C CONFIG_SUBSYSTEM_HOSTNAME '"xilinx-zcu111-2024_1"'
setcfg $C CONFIG_SUBSYSTEM_PRODUCT '"xilinx-zcu111-2024.1"'
setcfg $C CONFIG_SUBSYSTEM_INITRAMFS_IMAGE_NAME '"petalinux-initramfs-image"'
setcfg $C CONFIG_SUBSYSTEM_ADD_EEPROM_ALIAS y
setcfg $C CONFIG_SUBSYSTEM_ADD_RTC_ALIAS y
# QSPI layout: 2024.1 partition names, but the ZCU111's own 30 MB boot partition
# (AMD's 2022.1 ZCU111 BSP, and AMD's v3.1.1 ZCU111 image's device tree).
setcfg $C CONFIG_SUBSYSTEM_FLASH_PSU_QSPI_0_BANKLESS_PART0_SIZE 0x01e00000
setcfg $C CONFIG_SUBSYSTEM_FLASH_PSU_QSPI_0_BANKLESS_PART1_NAME '"qspi-bootenv"'
setcfg $C CONFIG_SUBSYSTEM_FLASH_PSU_QSPI_0_BANKLESS_PART1_SIZE 0x40000
setcfg $C CONFIG_SUBSYSTEM_FLASH_PSU_QSPI_0_BANKLESS_PART2_NAME '"qspi-kernel"'
setcfg $C CONFIG_SUBSYSTEM_FLASH_PSU_QSPI_0_BANKLESS_PART2_SIZE 0x2400000
# The design also enables UART1 (on EMIO, so no pins without PL logic), and the
# 2024.1 tools default TF-A's console to it; AMD's ZCU111 BSPs use UART0.
setcfg $C CONFIG_SUBSYSTEM_TF-A_SERIAL_PSU_UART_0_SELECT y
sed -i 's|^CONFIG_SUBSYSTEM_TF-A_SERIAL_PSU_UART_1_SELECT=y|# CONFIG_SUBSYSTEM_TF-A_SERIAL_PSU_UART_1_SELECT is not set|' $C
petalinux-config --silentconfig

# meta-user, as in AMD's 2024.1 RFSoC BSPs plus the ZCU111's SD-FEC.
M=project-spec/meta-user
echo 'IMAGE_BOOT_FILES:zynqmp = "BOOT.BIN boot.scr Image ramdisk.cpio.gz.u-boot  rootfs.cpio.gz.u-boot"' >> $M/conf/petalinuxbsp.conf
printf 'CONFIG_rfdc\nCONFIG_rfdc-read-write\nCONFIG_rfdc-selftest\nCONFIG_sdfec\n' >> $M/conf/user-rootfsconfig
echo 'CONFIG_XILINX_SDFEC=y' >> $M/recipes-kernel/linux/linux-xlnx/bsp.cfg

R=project-spec/configs/rootfs_config
petalinux-config -c rootfs --silentconfig
for p in rfdc rfdc-read-write rfdc-selftest sdfec; do setcfg $R "CONFIG_${p}" y; done
petalinux-config -c rootfs --silentconfig

for k in CONFIG_YOCTO_MACHINE_NAME CONFIG_YOCTO_INCLUDE_MACHINE_NAME CONFIG_SUBSYSTEM_MACHINE_NAME CONFIG_SUBSYSTEM_SERIAL_TF-A_IP_NAME; do
    grep -E "^${k}=" $C
done
grep -E '^CONFIG_(rfdc|sdfec)' $R

mkdir -p "$(dirname "${OUT}")"
# petalinux-package bsp will not overwrite an existing BSP.
rm -f "${OUT}"
petalinux-package bsp -p "${WORK}/${NAME}" --output "${OUT}"
ls -la "${OUT}"
