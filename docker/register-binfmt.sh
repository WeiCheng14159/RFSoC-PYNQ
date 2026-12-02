#!/usr/bin/env bash
# Register qemu binfmt_misc handlers for arm/aarch64 on the HOST kernel.
#
#   docker/register-binfmt.sh <container-name>
#
# sdbuild chroots into the target rootfs (install_packages.sh runs
# `chroot $target bash qemu.sh`), which only works if the kernel knows to run
# foreign ELF binaries through qemu. Otherwise the build dies with
#     chroot: failed to run command 'bash': Exec format error
#
# binfmt_misc is global to the kernel (not namespaced on this kernel), so
# registering from inside the privileged build container registers for the
# host -- no host sudo needed. It is lost on every reboot.
#
# The F (fix binary) flag makes the kernel open the interpreter at registration
# time, so it resolves inside any chroot without existing in the target rootfs.
set -euo pipefail

CONTAINER_NAME="${1:?usage: $0 <container-name>}"

docker exec -u root -i "${CONTAINER_NAME}" bash -s <<'EOF'
set -euo pipefail
mountpoint -q /proc/sys/fs/binfmt_misc \
    || mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc
MASK='\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff'
register() {
    local name=$1 magic=$2 interp=$3
    if [ -e "/proc/sys/fs/binfmt_misc/${name}" ]; then
        echo "binfmt ${name}: already registered"
        return
    fi
    [ -x "${interp}" ] || { echo "ERROR: interpreter not found: ${interp}" >&2; exit 1; }
    echo ":${name}:M::${magic}:${MASK}:${interp}:OCF" > /proc/sys/fs/binfmt_misc/register
    echo "binfmt ${name}: registered -> ${interp}"
}
register qemu-aarch64 '\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00' /opt/qemu/bin/qemu-aarch64-static
register qemu-arm     '\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00' /opt/qemu/bin/qemu-arm-static
EOF
