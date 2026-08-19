# Ubuntu 20.04 build environment for PYNQ v3.0.1 / PetaLinux 2022.1 / Vitis 2022.1.
# PYNQ v3.0.1 setup_host.sh only accepts 18.04 or 20.04, and PetaLinux 2022.1 is
# validated on 20.04, so the base stays 20.04 even though the target rootfs is
# jammy. The host (Ubuntu 24.04) is not supported natively.
FROM ubuntu:20.04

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

RUN apt-get update \
    && apt-get install -y --no-install-recommends software-properties-common \
    && add-apt-repository -y universe \
    && add-apt-repository -y multiverse \
    && dpkg --add-architecture i386 \
    && apt-get update

RUN apt-get install -y --no-install-recommends \
        lsb-release ca-certificates sudo locales tzdata \
        # --- PYNQ v3.0 setup_host.sh package list ---
        bc libtool-bin gperf bison flex texi2html texinfo help2man gawk \
        libtool build-essential automake libglib2.0-dev libfdt-dev \
        device-tree-compiler qemu-user-static binfmt-support multistrap \
        git lib32z1 lib32stdc++6 libssl-dev kpartx dosfstools nfs-common \
        zerofree u-boot-tools rpm2cpio curl libsdl1.2-dev libpixman-1-dev \
        libc6-dev chrpath socat zlib1g-dev unzip rsync \
        python3-pip gcc-multilib xterm net-tools libidn11 ninja-build \
        python3-testresources libncurses6 gettext \
        # --- PetaLinux 2022.1 prerequisites (UG1144) ---
        autoconf cpio debianutils diffstat file gnupg2 iputils-ping iproute2 \
        libegl1-mesa libselinux1 libtinfo5 openssl pax python3 python3-dev \
        python3-git python3-jinja2 python3-pexpect python3-setuptools python3-subunit \
        screen tftpd-hpa wget xvfb xz-utils zstd \
        # 2022.1's installer sanity-check requires `less` (2020.2's did not)
        less \
        # --- PetaLinux installer sanity-checks ncurses5 (not 6) ---
        libncurses5 libncurses5-dev libswt-gtk-4-java tofrodos \
        # --- v3.x check_env.sh wants lib32ncurses6 on 20.04 (2.7.0 did not) ---
        lib32ncurses6 \
        # --- xsct (Vitis) needs xlsclients to start headlessly ---
        x11-utils \
        # --- i386 variants needed by PetaLinux / Vitis 32-bit binaries ---
        zlib1g:i386 libncurses5:i386 libtinfo5:i386 libstdc++6:i386 \
    && locale-gen en_US.UTF-8 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Create gmake symlink (Vitis expects it) before dropping privileges.
RUN [ -e /usr/bin/gmake ] || ln -s /usr/bin/make /usr/bin/gmake

# v3.x check_env.sh verifies these with `sudo -H python3 -m pip freeze`, so they
# must be in ROOT's site-packages -- installing them as the pynq user is not
# enough to satisfy the check.
RUN pip3 install --no-cache-dir numpy cffi

# Non-root user matching host UID/GID so bind-mounts are writable.
RUN groupadd -g ${GID} ${USERNAME} \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

# /opt toolchain dirs -- qemu is bind-mounted at runtime so toolchain installs
# persist. /opt/Xilinx is a bind-mount from the host install.
RUN mkdir -p /opt/qemu /opt/crosstool-ng /opt/Xilinx \
    && chown -R ${USERNAME}:${USERNAME} /opt/qemu /opt/crosstool-ng

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# GitHub turned off the unauthenticated git:// protocol in 2022; some Yocto
# recipes still declare git:// URLs. Rewrite to HTTPS so do_fetch can reach them.
RUN git config --global url."https://github.com/".insteadOf "git://github.com/"

# /usr/sbin and /sbin must be on PATH: the usbgadget package (RFSoC4x2's STAGE4)
# calls `mkfs -t fat` to build its FAT image, and mkfs lives in sbin. Without
# them the build dies with "mkfs: command not found" (exit 127). Boards that do
# not pull in usbgadget never notice.
ENV PATH=/opt/qemu/bin:/opt/crosstool-ng/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

CMD ["/bin/bash", "-l"]
