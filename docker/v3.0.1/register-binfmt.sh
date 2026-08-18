#!/usr/bin/env bash
# Register qemu binfmt_misc handlers for arm/aarch64 on the HOST kernel.
#
# sdbuild's stage4 chroots into an aarch64 rootfs (install_packages.sh runs
# `chroot $target bash qemu.sh`) but never copies a qemu binary into it, so this
# registration is what makes those chroots work. Without it the build dies with
#     chroot: failed to run command 'bash': Exec format error
#
# binfmt_misc is global to the kernel and is NOT namespaced, so this affects the
# host, and it is lost on every reboot -- re-run this after rebooting.
#
# The F (fix binary) flag is the important part: it makes the kernel open the
# interpreter at registration time and keep that descriptor, so the emulator
# resolves inside any chroot without having to exist at the same path in each
# target rootfs.
set -euo pipefail

QEMU_DIR="${QEMU_DIR:-/home/wei/Ssd2T/rfsoc-v2.7/opt/qemu/bin}"

A64_MAGIC='\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00'
ARM_MAGIC='\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00'
MASK='\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff'

mountpoint -q /proc/sys/fs/binfmt_misc \
    || sudo mount -t binfmt_misc none /proc/sys/fs/binfmt_misc

register() {
    local name=$1 magic=$2 interp=$3
    if [ -e "/proc/sys/fs/binfmt_misc/${name}" ]; then
        echo "${name}: already registered"
        return
    fi
    if [ ! -e "${interp}" ]; then
        echo "ERROR: interpreter not found: ${interp}" >&2
        exit 1
    fi
    echo ":${name}:M::${magic}:${MASK}:${interp}:OCF" \
        | sudo tee /proc/sys/fs/binfmt_misc/register > /dev/null
    echo "${name}: registered -> ${interp}"
}

register qemu-aarch64 "${A64_MAGIC}" "${QEMU_DIR}/qemu-aarch64-static"
register qemu-arm     "${ARM_MAGIC}" "${QEMU_DIR}/qemu-arm-static"
