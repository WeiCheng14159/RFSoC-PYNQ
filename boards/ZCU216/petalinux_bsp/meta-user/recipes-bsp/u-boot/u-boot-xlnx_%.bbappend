# PetaLinux 2022.1 and later (Yocto Honister+) require the ":" override syntax --
# '_append'/'_prepend' are no longer recognised as overrides and would be
# silently parsed as plain variable names.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://bsp.cfg \
            file://ethernet.cfg \
            "
