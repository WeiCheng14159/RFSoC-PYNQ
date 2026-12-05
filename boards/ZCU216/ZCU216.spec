# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause

ARCH_ZCU216 := aarch64
BSP_ZCU216 := ZCU216.bsp

# ZCU216 is not an upstream RFSoC-PYNQ board and carries no base overlay, so
# there is no bitstream to package into BOOT.BIN. Build through the FPGA
# manager instead, as ZCU208 and RFSoC4x2 do.
BITSTREAM_ZCU216 :=
FPGA_MANAGER_ZCU216 := 1

# rfsystem is deliberately omitted: it builds transmitter/receiver hierarchies
# against a base overlay, and ZCU216 has none.
STAGE4_PACKAGES_ZCU216 := pynq ethernet xrt xrfclk xrfdc xsdfec
STAGE4_PACKAGES_ZCU216 += smbus2 tics
STAGE4_PACKAGES_ZCU216 += wifi_dongle
