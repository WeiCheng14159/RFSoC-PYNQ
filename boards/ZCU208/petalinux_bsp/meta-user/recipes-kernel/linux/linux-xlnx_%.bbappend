SRC_URI += " file://bsp.cfg"
SRC_URI += " file://i2c.cfg"
# USB WiFi dongle drivers. Not "wifi.cfg": meta-pynq already has a fragment by that name.
SRC_URI += " file://rfsoc-wifi.cfg"

FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append = " \
"
