# PetaLinux 2022.1 and later (Yocto Honister+) -- see the u-boot bbappend for why this
# uses ':' rather than '_' override syntax.
FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# bsp.cfg is supplied by the BSP's own meta-user layer, not this directory.
SRC_URI += " file://bsp.cfg"
SRC_URI += " file://i2c.cfg"
# USB WiFi dongle drivers. Not "wifi.cfg": meta-pynq already has a fragment by that name.
SRC_URI += " file://rfsoc-wifi.cfg"
