# Ubuntu 20.04 build environment for PYNQ v2.7.0 / PetaLinux 2020.2 / Vitis 2020.2.
# PYNQ v2.7.0 setup_host.sh only accepts 18.04 or 20.04; PetaLinux 2020.2 officially
# targets 18.04 but works on 20.04. The host (Ubuntu 24.04) is not supported natively.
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

# Enable universe/multiverse and i386 multiarch BEFORE the big package install.
# ubuntu:20.04 has universe/multiverse in /etc/apt/sources.list already, but we
# set them explicitly to be safe, and we add i386 first so :i386 variants resolve.
RUN apt-get update \
    && apt-get install -y --no-install-recommends software-properties-common \
    && add-apt-repository -y universe \
    && add-apt-repository -y multiverse \
    && dpkg --add-architecture i386 \
    && apt-get update

RUN apt-get install -y --no-install-recommends \
        lsb-release ca-certificates sudo locales tzdata \
        # --- PYNQ v2.7 setup_host.sh package list ---
        bc libtool-bin gperf bison flex texi2html texinfo help2man gawk \
        libtool build-essential automake libglib2.0-dev libfdt-dev \
        device-tree-compiler qemu-user-static binfmt-support multistrap \
        git lib32z1 lib32stdc++6 libssl-dev kpartx dosfstools nfs-common \
        zerofree u-boot-tools rpm2cpio curl libsdl1.2-dev libpixman-1-dev \
        libc6-dev chrpath socat zlib1g-dev unzip rsync \
        python3-pip gcc-multilib xterm net-tools libidn11 ninja-build \
        python3-testresources libncurses6 gettext \
        # --- PetaLinux 2020.2 additional prerequisites (UG1144) ---
        autoconf cpio debianutils diffstat file gnupg2 iputils-ping iproute2 \
        libegl1-mesa libselinux1 libtinfo5 openssl pax pylint3 python3 python3-dev \
        python3-git python3-jinja2 python3-pexpect python3-setuptools python3-subunit \
        screen tftpd-hpa wget xvfb xz-utils zstd \
        # --- PetaLinux 2020.2 installer sanity-checks ncurses5 (not 6) ---
        libncurses5 libncurses5-dev libswt-gtk-4-java tofrodos \
        # --- sdbuild check_env.sh also wants lib32ncurses6 ---
        lib32ncurses6 less \
        # --- xsct (Vitis) needs xlsclients to start headlessly ---
        x11-utils \
        # --- i386 variants needed by PetaLinux / Vitis 32-bit binaries ---
        zlib1g:i386 libncurses5:i386 libtinfo5:i386 libstdc++6:i386 \
    && locale-gen en_US.UTF-8 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Create gmake symlink (Vitis expects it) before dropping privileges.
RUN [ -e /usr/bin/gmake ] || ln -s /usr/bin/make /usr/bin/gmake

# sdbuild check_env.sh verifies these with `sudo -H python3 -m pip freeze`, so
# they must be in ROOT's (system) pip, not the pynq user's.
RUN pip3 install --no-cache-dir numpy cffi

# Non-root user matching host UID/GID so bind-mounts are writable.
RUN groupadd -g ${GID} ${USERNAME} \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

# /opt toolchain dirs — qemu and crosstool-ng are bind-mounted at runtime so
# toolchain installs persist. /opt/Xilinx is a bind-mount from the host install.
RUN mkdir -p /opt/qemu /opt/crosstool-ng /opt/Xilinx \
    && chown -R ${USERNAME}:${USERNAME} /opt/qemu /opt/crosstool-ng

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# GitHub turned off the unauthenticated git:// protocol in 2022, but several
# Yocto 2020.2 recipes (lz4-native, ...) still fetch over it. Rewrite to HTTPS
# so bitbake's git fetcher can reach them.
RUN git config --global url."https://github.com/".insteadOf "git://github.com/"

# PATH includes the /opt toolchains once they are installed.
# /usr/sbin and /sbin must be on PATH: the usbgadget package (RFSoC4x2) calls
# `mkfs -t fat`, and mkfs lives in sbin.
ENV PATH=/opt/qemu/bin:/opt/crosstool-ng/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

CMD ["/bin/bash", "-l"]
