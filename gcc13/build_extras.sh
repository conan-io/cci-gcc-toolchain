#!/bin/bash

# Download, build and install libglvnd v1.3.2 using autotools

set -e

SYSROOT="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot"
INSTALL_PREFIX="/usr"
BUILD_DIR="/tmp/gl-builds"
PARALLEL_JOBS=$(nproc)

export PKG_CONFIG_PATH=
export PKG_CONFIG_LIBDIR=${SYSROOT}/usr/lib/pkgconfig:${SYSROOT}/usr/share/pkgconfig
export PKG_CONFIG_SYSROOT_DIR=${SYSROOT}



mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

python -m venv venv-meson
venv-meson/bin/python -m pip install meson ninja

export PATH="$BUILD_DIR/venv-meson/bin:$PATH"

# Helper function to build packages
build_pkg() {
    local url="$1"
    local dirname="$2"
    local configure_args="$3"

    cd "$BUILD_DIR"
    
    if [ ! -d "$dirname" ]; then
        echo "⬇️  Downloading $dirname..."
        wget -c -q --show-progress "$url" -O "${dirname}.tar.gz"
        echo "📦 Extracting $dirname..."
        tar -xf "${dirname}.tar.gz" 2>/dev/null
    fi

    cd "$dirname"

    # Special handling for glu packages - patch error.c if needed
    if [[ "$dirname" == glu-* ]]; then
        if [ -f "src/libutil/error.c" ]; then
            echo "🔧 Patching libutil/error.c for $dirname..."
            sed -i 's/#include <GL\/glu\.h>/#include <stddef.h>\n#include <GL\/glu.h>/' src/libutil/error.c
        fi
    fi

    
    echo "⚙️  Configuring $dirname..."
    
    if [ ! -f "./configure" ]; then
        ./autogen.sh --prefix="$INSTALL_PREFIX" $configure_args
    fi
    
    ./configure --prefix="$INSTALL_PREFIX" $configure_args


    echo "🔨 Compiling $dirname..."
    make -j"$PARALLEL_JOBS"

    echo "🚀 Installing $dirname..."
    make install DESTDIR="$SYSROOT"
    rm ${SYSROOT}${INSTALL_PREFIX}/lib/lib*.la || true

    echo "✅ $dirname Installed."
    echo "--------------------------------------------------------"
}

# Helper function to build packages using meson
build_pkg_meson() {
    local url="$1"
    local dirname="$2"
    local meson_args="$3"

    cd "$BUILD_DIR"
    
    if [ ! -d "$dirname" ]; then
        echo "⬇️  Downloading $dirname..."
        wget -c -q --show-progress "$url" -O "${dirname}.tar.gz"
        echo "📦 Extracting $dirname..."
        tar -xf "${dirname}.tar.gz" 2>/dev/null
    fi

    cd "$dirname"

    echo "⚙️  Configuring $dirname with meson..."
    meson setup builddir --prefix="$INSTALL_PREFIX" $meson_args

    echo "🔨 Compiling $dirname..."
    meson compile -C builddir -j"$PARALLEL_JOBS"

    echo "🚀 Installing $dirname..."
    DESTDIR="$SYSROOT" meson install -C builddir

    echo "✅ $dirname Installed."
    echo "--------------------------------------------------------"
}

build_pkg "https://gitlab.freedesktop.org/glvnd/libglvnd/-/archive/v1.3.2/libglvnd-v1.3.2.tar.gz" "libglvnd-v1.3.2"

build_pkg "https://mesa.freedesktop.org/archive/glu/glu-9.0.0.tar.bz2" "glu-9.0.0"

build_pkg_meson "https://dri.freedesktop.org/libdrm/libdrm-2.4.107.tar.xz" "libdrm-2.4.107" "-Dlibkms=false -Dintel=false -Dradeon=false -Damdgpu=false -Dnouveau=false -Dvmwgfx=false -Domap=false -Dexynos=false -Dfreedreno=false -Dtegra=false -Dvc4=false -Detnaviv=false -Dcairo-tests=false -Dman-pages=false -Dvalgrind=false -Dfreedreno-kgsl=false -Dinstall-test-programs=false -Dudev=false"

build_pkg "https://github.com/intel/libva/releases/download/2.13.0/libva-2.13.0.tar.bz2" "libva-2.13.0"

build_pkg "https://gitlab.freedesktop.org/vdpau/libvdpau/-/archive/libvdpau-1.1.1/libvdpau-libvdpau-1.1.1.tar.gz" "libvdpau-libvdpau-1.1.1"

# # Download the source
# wget https://gitlab.freedesktop.org/glvnd/libglvnd/-/archive/v1.3.2/libglvnd-v1.3.2.tar.gz

# # Extract
# tar -xzf libglvnd-v1.3.2.tar.gz
# cd libglvnd-v1.3.2

# # Generate configure script
# autoreconf -fiv

# # Configure, build and install
# ./configure --prefix=${INSTALL_PREFIX}
# make -j${PARALLEL_JOBS}
# # Install
# make install DESTDIR="$SYSROOT"
# rm ${SYSROOT}${INSTALL_PREFIX}/lib/lib*.la || true


# echo "libglvnd v1.3.2 installed successfully"