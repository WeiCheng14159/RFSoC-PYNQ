# Ubuntu 22.04 build environment for RFSoC-PYNQ v3.1.1 / PYNQ v3.1 /
# Vivado + PetaLinux 2024.1. Based on PYNQ's own sdbuild/Dockerfile (v3.1.1),
# with the fixes the v2.7.0 and v3.0.1 containers needed. qemu and crosstool-ng
# are not built here: the same QEMU 5.2.0 / crosstool-ng 1.24.0 installs are
# bind-mounted from the host (see run.sh).
FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive
ARG USERNAME=pynq
ARG UID=1000
ARG GID=1000

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TZ=Etc/UTC

# PetaLinux requires /bin/sh to be bash (not dash).
RUN echo "dash dash/sh boolean false" | debconf-set-selections \
    && dpkg-reconfigure --frontend=noninteractive dash

RUN dpkg --add-architecture i386 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        lsb-release ca-certificates sudo locales tzdata software-properties-common \
        # --- PYNQ v3.1 sdbuild Dockerfile / setup_host.sh package list ---
        bc libtool-bin gperf bison flex texi2html texinfo help2man gawk libtool \
        build-essential automake libglib2.0-dev libfdt-dev device-tree-compiler \
        qemu-user-static binfmt-support multistrap git lib32z1 lib32stdc++6 \
        libssl-dev kpartx dosfstools nfs-common zerofree u-boot-tools rpm2cpio \
        libsdl1.2-dev libpixman-1-dev libc6-dev chrpath socat zlib1g-dev unzip \
        rsync python3-pip gcc-multilib xterm net-tools ninja-build python3-testresources \
        libncurses5-dev libncursesw5-dev vim nano tmux zip dnsutils curl wget \
        dbus-x11 libgtk2.0-0 xvfb libbz2-1.0 libidn12 libncurses6 lib32ncurses6 \
        # --- PetaLinux 2024.1 host prerequisites (UG1144) ---
        iproute2 iputils-ping python3 python3-dev python3-git python3-jinja2 \
        python3-pexpect python3-subunit libegl1-mesa libselinux1 libtinfo5 \
        libncurses5 cpio pax gzip xz-utils zstd lz4 file diffstat autoconf \
        gnupg debianutils screen tftpd-hpa pylint less \
        # --- xsct needs xlsclients to start headlessly ---
        x11-utils \
        # --- i386 variants for 32-bit tool binaries ---
        zlib1g:i386 libncurses5:i386 libtinfo5:i386 libstdc++6:i386 \
    && locale-gen en_US.UTF-8 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN [ -e /usr/bin/gmake ] || ln -s /usr/bin/make /usr/bin/gmake

# sdbuild check_env.sh verifies these with `sudo -H python3 -m pip freeze`, so
# they must be in ROOT's (system) pip, not the pynq user's.
RUN pip3 install --no-cache-dir --upgrade "setuptools>=24.2.0" numpy cffi

# Chroots copy the host resolver config from here (PYNQ sdbuild Dockerfile).
RUN mkdir -p /run/systemd/resolve \
    && cp -L /etc/resolv.conf /run/systemd/resolve/stub-resolv.conf || true

# Non-root user matching host UID/GID so bind-mounts are writable.
RUN groupadd -g ${GID} ${USERNAME} \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

RUN mkdir -p /opt/qemu /opt/crosstool-ng /opt/Xilinx \
    && chown -R ${USERNAME}:${USERNAME} /opt/qemu /opt/crosstool-ng

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# GitHub turned off the unauthenticated git:// protocol; some Yocto recipes
# still declare git:// URLs. Rewrite to HTTPS so do_fetch can reach them.
RUN git config --global url."https://github.com/".insteadOf "git://github.com/"

# /usr/sbin and /sbin must be on PATH: usbgadget (RFSoC4x2) calls `mkfs -t fat`.
ENV PATH=/opt/qemu/bin:/opt/crosstool-ng/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
# Upstream PYNQ's 2024.1 container preloads libudev for the Xilinx tools.
ENV LD_PRELOAD=/lib/x86_64-linux-gnu/libudev.so.1

CMD ["/bin/bash", "-l"]
