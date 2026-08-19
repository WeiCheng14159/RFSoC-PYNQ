# PetaLinux 2022.1 is Yocto Honister, which rejects the old '_append'/'_prepend'
# override syntax outright:
#   Variable SRC_URI_append contains an operation using the old override syntax
# so parsing u-boot-xlnx fails and the whole build stops before device-tree.
#
# The old SRC_URI_append line also referenced file://platform-top.h, which does
# not exist in files/ here -- it was dead weight, so it is dropped rather than
# converted.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://bsp.cfg \
            file://ethernet.cfg \
            "
