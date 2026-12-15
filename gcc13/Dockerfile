FROM redhat/ubi8:latest AS crosstoolng

LABEL maintainer="Conan.io <info@conan.io>"

RUN yum install -y \
    diffutils \
    wget \
    git \
    xz-libs \
    bzip2 \
    unzip \
    ca-certificates \
    autoconf \
    automake \
    make \
    file \
    # bison \
    # flex \
    gawk \
    gettext \
    gcc \
    gcc-c++ \
    glibc-gconv-extra.x86_64 \
    # gperf \
    help2man \
    patch \
    python3 \
    ncurses-devel \
    libtool \
    libtool-ltdl \
    rsync \
    sudo \
    xz
    # texinfo

# gettext (for autopoint)
RUN wget -q https://ftp.gnu.org/pub/gnu/gettext/gettext-0.22.5.tar.gz \
    && tar xzf gettext-0.22.5.tar.gz -C /root \
    && cd /root/gettext-0.22.5 \
    && ./configure \
    && make -j \
    && make install

# flex 
RUN wget -q https://github.com/westes/flex/releases/download/v2.6.4/flex-2.6.4.tar.gz \
    && tar xzf flex-2.6.4.tar.gz -C /root \
    && cd /root/flex-2.6.4 \
    && ./configure --disable-shared \
    && make -j \
    && make install

# texinfo
RUN wget -q https://ftp.gnu.org/gnu/texinfo/texinfo-7.2.tar.xz \
    && tar -xf texinfo-7.2.tar.xz -C /root \
    && cd /root/texinfo-7.2 \
    && ./configure \
    && make -j \
    && make install

# bison
RUN wget -q https://ftp.gnu.org/gnu/bison/bison-3.8.2.tar.gz \
    && tar xzf bison-3.8.2.tar.gz -C /root \
    && cd /root/bison-3.8.2 \
    && ./configure \
    && make -j \
    && make install

ARG CROSSTOOLNG_VERSION=1.28.0

RUN wget -q -o /root/crosstool-ng-${CROSSTOOLNG_VERSION}.tar.xz http://crosstool-ng.org/download/crosstool-ng/crosstool-ng-${CROSSTOOLNG_VERSION}.tar.xz \
    && tar -Jxf crosstool-ng-${CROSSTOOLNG_VERSION}.tar.xz -C /root

# INFO: Generate the configure script
RUN cd /root/crosstool-ng-${CROSSTOOLNG_VERSION} \
    && ./bootstrap

# INFO: Build ct-ng and install configuration files required by the toolchain
RUN mkdir /root/crosstool-ng-${CROSSTOOLNG_VERSION}/build \
    && cd /root/crosstool-ng-${CROSSTOOLNG_VERSION}/build \
    && ../configure --prefix=/opt/crosstool-ng-${CROSSTOOLNG_VERSION} \
    && make -j \
    && make install

RUN mkdir -p /opt/cci && chmod -R 777 /opt/cci

# Create a non-root user 'builder' with home directory
RUN useradd -m -s /bin/bash builder \
    && echo "builder ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

RUN mkdir -p /opt/cci/gcc13 && chmod -R 777 /opt/cci/gcc13 && chown -R builder:builder /opt/cci/gcc13
USER builder
WORKDIR /home/builder


ENV PATH=/opt/crosstool-ng-${CROSSTOOLNG_VERSION}/bin:$PATH

RUN mkdir -p /home/builder/build && mkdir -p /home/builder/build/src

WORKDIR /home/builder/build
COPY toolchain.config /home/builder/build/.config
COPY patches/ /home/builder/build/patches

# Build date (YYYYMMDD), embedded in the compiler's version string through
# CT_TOOLCHAIN_PKGVERSION in toolchain.config (e.g. "gcc (cci-gcc13.4-20261215) 13.4.0").
# Declared right before ct-ng so that changing it only invalidates this step.
ARG CCI_BUILD_DATE=unknown

RUN ct-ng build

# Set up symlinks for the toolchain binaries
RUN sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-gcc /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/gcc \
    && sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-cpp /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/cpp \
    && sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-g++ /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/g++ \
    && sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-gcc /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/cc \
    && sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-g++ /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/c++ \
    && sudo ln -s /opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-strings /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/strings


FROM ubuntu:noble AS sysroot-builder

COPY --from=crosstoolng /opt/cci/gcc13 /opt/cci/gcc13

ENV PATH=/opt/cci/gcc13/x86_64-linux-gnu/bin:/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin:$PATH

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends --no-install-suggests \
        autoconf \
        automake \
        bzip2 \
        ca-certificates \
        curl \
        file \
        gettext \
        intltool \
        #libtool-bin \
        llvm-19 \
        m4 \
        make \
        nano \
        perl \
        pkg-config \
        wget \
        xz-utils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /root/builder

# Install libtool but avoid installing libtool package which brings in the native toolchain
# (we gont want the system gcc compiler)
RUN apt-get update && apt download libtool-bin libtool \
    && dpkg -i --ignore-depends=libtool libtool-*.deb \
    && dpkg -i --ignore-depends=gcc --ignore-depends=c-compiler --ignore-depends=cpp --ignore-depends=libc6-dev libtool_*.deb \
    && rm libtool*.deb \
    && rm -rf /var/lib/apt/lists/*

# dpkg -i --ignore-depends=gcc --ignore-depends=c-compiler --ignore-depends=cpp --ignore-depends=libc6-dev libtool_2.4.7-7build1_all.deb 

# Download python 3.11 (older x11 requires an olver python)
RUN wget -q https://github.com/indygreg/python-build-standalone/releases/download/20250712/cpython-3.11.13+20250712-x86_64-unknown-linux-gnu-install_only.tar.gz \
    && tar -xzf cpython-3.11.13+20250712-x86_64-unknown-linux-gnu-install_only.tar.gz -C /opt \
    && mv /opt/python /opt/python3.11 \
    && rm cpython-3.11.13+20250712-x86_64-unknown-linux-gnu-install_only.tar.gz

ENV PATH=/opt/python3.11/bin:$PATH

COPY build_x11.sh /root/builder/build_x11.sh
COPY fixesproto-6.patch /root/builder/fixesproto-6.patch
RUN chmod +x /root/builder/build_x11.sh \
    && /root/builder/build_x11.sh

COPY build_libuuid.sh /root/builder/build_libuuid.sh
RUN chmod +x /root/builder/build_libuuid.sh \
    && /root/builder/build_libuuid.sh

COPY build_extras.sh /root/builder/build_extras.sh
RUN chmod +x /root/builder/build_extras.sh \
    && /root/builder/build_extras.sh

COPY udev/ /root/builder/udev/
COPY libudev.sh /root/builder/libudev.sh
RUN chmod +x /root/builder/libudev.sh \
    && /root/builder/libudev.sh


# # Cleanup: discard the contents of the previous stages, start from a clean ubuntu:noble
# # and only copy the contents of the toolchain folder at /opt/cci/aarch64-linux-gnu
FROM ubuntu:noble

COPY --from=sysroot-builder /opt/cci/gcc13 /opt/cci/gcc13

RUN apt-get update && apt-get install -y --no-install-recommends --no-install-suggests \
        ca-certificates \
        cmake \
        file \
        gettext \
        git \
# groff is needed by a single recipe (openldap)
        groff \
        make \
        nano \
        perl \
        pkg-config \
        python3 \
        python3-venv \
        python3-jinja2 \
        wget \
        xz-utils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /root
RUN python3 -m venv venv \
    && ./venv/bin/pip install git+https://github.com/jcar87/conan.git@lcc/testing/2.23-rpath-link  \
    && ln -s /root/venv/bin/conan /usr/bin/conan

# Copy pkg-config wrapper script
COPY pkg-config /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/bin/pkg-config

# Copy pkg.m4 (needed if anything calls autoreconf)
COPY pkg.m4 /opt/cci/gcc13/x86_64-linux-gnu/share/aclocal/pkg.m4

# Copy extensions: cci-create and reduce conandata hook and global.conf
COPY conan-extensions/ /root/.conan2/extensions/
COPY profiles/ /root/.conan2/profiles/
COPY global.conf /root/.conan2/

# Create directories for conan caches
RUN mkdir -p /opt/conan/download_cache \
    && mkdir -p /opt/conan/source_cache \
    && mkdir -p /opt/conan/cache

# RUN conan profile detect
RUN conan profile show

# Runtime for system dependencies
ENV RUNTIME_PACKAGES="libgl1 libglx0 xkb-data libudev0 libxrandr2 libxcb-dri2-0 libxcursor1 libxcb-composite0 libgomp1 libxcb-ewmh2 libxv1 libxcb-shape0 libxcb-res0 libva2 libvdpau1 libva-drm2 libxcb-render0 libegl1 libglu1-mesa libva-x11-2 libsm6 libxinerama1"

RUN apt-get update && apt-get install -y --no-install-recommends --no-install-suggests \
        $RUNTIME_PACKAGES \
    && rm -rf /var/lib/apt/lists/*

