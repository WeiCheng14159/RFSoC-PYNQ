#! /bin/bash
# usb-modeswitch switches dongles that first appear as a "driver CD" (USB mass
# storage, e.g. Realtek 0bda:1a2b) into WiFi mode, through its udev rules.

set -x
set -e

export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends usb-modeswitch usb-modeswitch-data || {
	apt-get update
	apt-get install -y --no-install-recommends usb-modeswitch usb-modeswitch-data
}
