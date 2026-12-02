#! /bin/bash
# Copyright (C) 2022 Xilinx, Inc
# SPDX-License-Identifier: BSD-3-Clause

set -x
set -e

. /etc/environment
for f in /etc/profile.d/*.sh; do source $f; done

export HOME=/root
export BOARD=${PYNQ_BOARD}
export PYNQ_JUPYTER_NOTEBOOKS=/home/xilinx/jupyter_notebooks
# Pin to the release that was current when this v2.7 tree was cut
# (2022-06); master now targets newer PYNQ.
TAG_VERSION=v0.4.2

cd /root
if [ ! -d "/root/rfsoc_sam_build" ]; then
	git clone --depth 1 --branch ${TAG_VERSION} https://github.com/strath-sdr/rfsoc_sam rfsoc_sam_build
fi
cd /root/rfsoc_sam_build
python3 -m pip install .

cd /root
rm -rf rfsoc_sam_build
