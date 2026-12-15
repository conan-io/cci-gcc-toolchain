#!/bin/bash
set -e

# apt install build-essential python3 pkg-config libtool autoconf automake gperf bison flex python3-xcbgen libssl-dev zlib1g-dev wget tar
#/root/install/xorg-leap15.4/lib/python3.9/site-packages/xcbgen/align.py

# --- CONFIGURATION ---
# Prefix: Where the 
#INSTALL_PREFIX="/usr"
SYSROOT="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot"
#INSTALL_PREFIX="${SYSROOT}/usr"
INSTALL_PREFIX="/usr"
BUILD_DIR="/tmp/xorg-build"
PARALLEL_JOBS=$(nproc)

# Export environment variables so the build system finds dependencies immediately
#export PKG_CONFIG_PATH="${INSTALL_PREFIX}/lib/pkgconfig:${INSTALL_PREFIX}/share/pkgconfig"
#export PKG_CONFIG_PATH="${SYSROOT}/${INSTALL_PREFIX}/lib/pkgconfig:${SYSROOT}/${INSTALL_PREFIX}/share/pkgconfig"
export PKG_CONFIG_PATH=
export PKG_CONFIG_LIBDIR=${SYSROOT}/usr/lib/pkgconfig:${SYSROOT}/usr/share/pkgconfig
export PKG_CONFIG_SYSROOT_DIR=${SYSROOT}

#export LD_LIBRARY_PATH="${INSTALL_PREFIX}/lib"
#export PATH="${INSTALL_PREFIX}/bin:$PATH"
#export ACLOCAL_PATH="${INSTALL_PREFIX}/share/aclocal"
#export ACLOCAL="aclocal -I ${ACLOCAL_PATH}"
#export LDFLAGS="-Wl,-rpath-link=${INSTALL_PREFIX}/lib -L${INSTALL_PREFIX}/lib"
#export LDFLAGS="-L${SYSROOT}/${INSTALL_PREFIX}/lib"

#export CC="/opt/cci/gcc13/x86_64-linux-gnu/bin/x86_64-linux-gnu-gcc"
#export CFLAGS="-I${INSTALL_PREFIX}/include"
export XCBPROTO_XCBINCLUDEDIR="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/share/xcb"
export XCBPROTO_XCBPYTHONDIR="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/lib/python3.11/site-packages"
export KEYSYMDEFDIR="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/include"
# Ensure install directories exist
mkdir -p "$INSTALL_PREFIX/share/aclocal"
mkdir -p "$BUILD_DIR"

echo "========================================================"
echo "Building OpenSUSE Leap 15.4 X11 Stack"
echo "Target: $INSTALL_PREFIX"
echo "Jobs:   $PARALLEL_JOBS"
echo "========================================================"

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

    # Special fix for xcb-proto Python 3.9+ compatibility
    if [[ "$dirname" == xcb-proto* ]]; then
        echo "🔧 Applying Python 3.9+ fix for libxcb..."
        find . -name "align.py" -type f -exec sed -i 's/from fractions import gcd/from math import gcd/' {} \;
    fi

    # Patch fixesproto-5
    if [[ "$dirname" == fixesproto-5.0 ]]; then
        echo "🔧 Applying patch for fixesproto-5.0..."
        patch -p1 -i /root/builder/fixesproto-6.patch
    fi

    
    echo "⚙️  Configuring $dirname..."
    # autoreconf is sometimes needed for older tarballs on newer build systems
    if [ ! -f "./configure" ]; then
        ./autogen.sh --prefix="$INSTALL_PREFIX" $configure_args
    else
        ./configure --prefix="$INSTALL_PREFIX" $configure_args
    fi

    echo "🔨 Compiling $dirname..."
    make -j"$PARALLEL_JOBS"

    echo "🚀 Installing $dirname..."
    make install DESTDIR="$SYSROOT"
    rm ${SYSROOT}${INSTALL_PREFIX}/lib/lib*.la || true

    echo "✅ $dirname Installed."
    echo "--------------------------------------------------------"
}

# =============================================================================
# SYSTEM DEPENDENCIES
# =============================================================================

# zlib 1.2.11 (Standard compression library required by some components)
build_pkg "https://zlib.net/fossils/zlib-1.2.11.tar.gz" "zlib-1.2.11"


# =============================================================================
# TIER 0: PROTOCOLS & MACROS (The Foundation)
# =============================================================================

# util-macros 1.19.2 (Leap 15.4 version)
build_pkg "https://xorg.freedesktop.org/archive/individual/util/util-macros-1.19.2.tar.gz" "util-macros-1.19.2"

# xorgproto 2021.5 (Standard for Leap 15.4/SLE 15 SP4)
# build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xorgproto-2021.5.tar.gz" "xorgproto-2021.5" --enable-legacy


build_pkg "https://xorg.freedesktop.org/archive/individual/proto/applewmproto-1.4.2.tar.gz" "applewmproto-1.4.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/bigreqsproto-1.1.2.tar.gz" "bigreqsproto-1.1.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/compositeproto-0.4.2.tar.gz" "compositeproto-0.4.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/damageproto-1.2.1.tar.gz" "damageproto-1.2.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/dmxproto-2.3.1.tar.gz" "dmxproto-2.3.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/dri2proto-2.8.tar.gz" "dri2proto-2.8"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/dri3proto-1.0.tar.gz" "dri3proto-1.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/evieext-1.1.1.tar.gz" "evieext-1.1.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/fixesproto-5.0.tar.gz" "fixesproto-5.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/fontcacheproto-0.1.3.tar.gz" "fontcacheproto-0.1.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/fontsproto-2.1.3.tar.gz" "fontsproto-2.1.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/glproto-1.4.17.tar.gz" "glproto-1.4.17"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/inputproto-2.3.2.tar.gz" "inputproto-2.3.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/kbproto-1.0.7.tar.gz" "kbproto-1.0.7"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/presentproto-1.1.tar.gz" "presentproto-1.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/printproto-1.0.5.tar.gz" "printproto-1.0.5"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/randrproto-1.5.0.tar.gz" "randrproto-1.5.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/recordproto-1.14.2.tar.gz" "recordproto-1.14.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/renderproto-0.11.1.tar.gz" "renderproto-0.11.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/resourceproto-1.2.0.tar.gz" "resourceproto-1.2.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/scrnsaverproto-1.2.2.tar.gz" "scrnsaverproto-1.2.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/trapproto-3.4.3.tar.gz" "trapproto-3.4.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/videoproto-2.3.3.tar.gz" "videoproto-2.3.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/windowswmproto-1.0.4.tar.gz" "windowswmproto-1.0.4"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xproto-7.0.31.tar.gz" "xproto-7.0.31"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xcmiscproto-1.2.2.tar.gz" "xcmiscproto-1.2.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xextproto-7.3.0.tar.gz" "xextproto-7.3.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86bigfontproto-1.2.0.tar.gz" "xf86bigfontproto-1.2.0"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86dgaproto-2.1.tar.gz" "xf86dgaproto-2.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86driproto-2.1.1.tar.gz" "xf86driproto-2.1.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86miscproto-0.9.3.tar.gz" "xf86miscproto-0.9.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86rushproto-1.1.2.tar.gz" "xf86rushproto-1.1.2"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xf86vidmodeproto-2.3.tar.gz" "xf86vidmodeproto-2.3"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xineramaproto-1.2.1.tar.gz" "xineramaproto-1.2.1"
build_pkg "https://xorg.freedesktop.org/archive/individual/proto/xproxymanagementprotocol-1.0.3.tar.gz" "xproxymanagementprotocol-1.0.3"

# xcb-proto 1.13 (Matches libxcb 1.13 used in SLE 15)
build_pkg "https://xorg.freedesktop.org/archive/individual/xcb/xcb-proto-1.13.tar.gz" "xcb-proto-1.13"

# xtrans 1.4.0 (Standard for this era)
# build_pkg "https://www.x.org/releases/individual/lib/xtrans-1.4.0.tar.gz" "xtrans-1.4.0"

build_pkg "https://www.x.org/releases/individual/lib/xtrans-1.3.5.tar.gz" "xtrans-1.3.5"

# pthread-stubs 0.4
build_pkg "https://xcb.freedesktop.org/dist/libpthread-stubs-0.4.tar.gz" "libpthread-stubs-0.4"

# =============================================================================
# TIER 1: XCB CORE & LOW LEVEL
# =============================================================================

# libXau 1.0.8
build_pkg "https://www.x.org/releases/individual/lib/libXau-1.0.8.tar.gz" "libXau-1.0.8"

# libXdmcp 1.1.2
build_pkg "https://www.x.org/releases/individual/lib/libXdmcp-1.1.2.tar.gz" "libXdmcp-1.1.2"

# libxcb 1.13 (The crucial version for Leap 15.x compatibility)
# Provides: xcb, xcb-shm, xcb-dri3, etc.
build_pkg "https://xorg.freedesktop.org/archive/individual/xcb/libxcb-1.13.1.tar.gz" "libxcb-1.13.1"

# =============================================================================
# TIER 2: XCB UTILITIES (Versions frozen in Leap 15.0-15.4)
# =============================================================================

# xcb-util 0.4.0 (atom, aux, event)
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-0.4.0.tar.gz" "xcb-util-0.4.0" --with-sysroot="${SYSROOT}"

# xcb-util-image 0.4.0
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-image-0.4.0.tar.gz" "xcb-util-image-0.4.0"

# xcb-util-keysyms 0.4.0
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-keysyms-0.4.0.tar.gz" "xcb-util-keysyms-0.4.0"

# xcb-util-renderutil 0.3.9
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-renderutil-0.3.9.tar.gz" "xcb-util-renderutil-0.3.9"

# xcb-util-wm 0.4.1 (icccm, ewmh)
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-wm-0.4.1.tar.gz" "xcb-util-wm-0.4.1"

# xcb-util-cursor 0.1.3
build_pkg "https://xcb.freedesktop.org/dist/xcb-util-cursor-0.1.3.tar.gz" "xcb-util-cursor-0.1.3"

# =============================================================================
# TIER 3: CORE X11 LIBRARIES (Leap 15.4 Specifics)
# =============================================================================

# libX11 1.6.5 (The distinctively old version used in Leap 15)
build_pkg "https://www.x.org/releases/individual/lib/libX11-1.6.5.tar.gz" "libX11-1.6.5"

# libXext 1.3.3
build_pkg "https://www.x.org/releases/individual/lib/libXext-1.3.3.tar.gz" "libXext-1.3.3"

# libXfixes 5.0.3 (Note: Leap 15.4 used 5.x/6.0 mix, 5.0.3 is the safe baseline for 1.6.5 X11)
#build_pkg "https://www.x.org/releases/individual/lib/libXfixes-5.0.3.tar.gz" "libXfixes-5.0.3"

build_pkg "https://www.x.org/releases/individual/lib/libXfixes-6.0.0.tar.gz" "libXfixes-6.0.0"

# libXrender 0.9.10
build_pkg "https://www.x.org/releases/individual/lib/libXrender-0.9.10.tar.gz" "libXrender-0.9.10"

# libICE 1.0.9
build_pkg "https://www.x.org/releases/individual/lib/libICE-1.0.9.tar.gz" "libICE-1.0.9"

# libSM 1.2.2
build_pkg "https://www.x.org/releases/individual/lib/libSM-1.2.2.tar.gz" "libSM-1.2.2"

# libXt 1.1.5
build_pkg "https://www.x.org/releases/individual/lib/libXt-1.1.5.tar.gz" "libXt-1.1.5" --with-appdefaultdir=${INSTALL_PREFIX}/share/X11/app-defaults

# =============================================================================
# TIER 4: EXTENSIONS & UTILS (Leap 15.4 Versions)
# =============================================================================

# libfontenc 1.1.3
build_pkg "https://www.x.org/releases/individual/lib/libfontenc-1.1.3.tar.gz" "libfontenc-1.1.3"

# libXmu 1.1.2
build_pkg "https://www.x.org/releases/individual/lib/libXmu-1.1.2.tar.gz" "libXmu-1.1.2"

# libXpm 3.5.12
build_pkg "https://www.x.org/releases/individual/lib/libXpm-3.5.12.tar.gz" "libXpm-3.5.12"

# libXaw 1.0.13
build_pkg "https://www.x.org/releases/individual/lib/libXaw-1.0.13.tar.gz" "libXaw-1.0.13"

# libXcomposite 0.4.4
build_pkg "https://www.x.org/releases/individual/lib/libXcomposite-0.4.4.tar.gz" "libXcomposite-0.4.4"

# libXcursor 1.1.15
build_pkg "https://www.x.org/releases/individual/lib/libXcursor-1.1.15.tar.gz" "libXcursor-1.1.15"

# libXdamage 1.1.4
build_pkg "https://www.x.org/releases/individual/lib/libXdamage-1.1.4.tar.gz" "libXdamage-1.1.4"

# libXi 1.7.9
build_pkg "https://www.x.org/releases/individual/lib/libXi-1.7.9.tar.gz" "libXi-1.7.9"

# libXinerama 1.1.4
build_pkg "https://www.x.org/releases/individual/lib/libXinerama-1.1.4.tar.gz" "libXinerama-1.1.4"

# libXrandr 1.5.1
build_pkg "https://www.x.org/releases/individual/lib/libXrandr-1.5.1.tar.gz" "libXrandr-1.5.1"

# libXres 1.2.0
build_pkg "https://www.x.org/releases/individual/lib/libXres-1.2.0.tar.gz" "libXres-1.2.0"

# libXScrnSaver 1.2.2
build_pkg "https://www.x.org/releases/individual/lib/libXScrnSaver-1.2.2.tar.gz" "libXScrnSaver-1.2.2"

# libXtst 1.2.3
build_pkg "https://www.x.org/releases/individual/lib/libXtst-1.2.3.tar.gz" "libXtst-1.2.3"

# libXv 1.0.11
build_pkg "https://www.x.org/releases/individual/lib/libXv-1.0.11.tar.gz" "libXv-1.0.11"

# libXxf86vm 1.1.4
build_pkg "https://www.x.org/releases/individual/lib/libXxf86vm-1.1.4.tar.gz" "libXxf86vm-1.1.4"

# libxkbfile 1.0.9
build_pkg "https://www.x.org/releases/individual/lib/libxkbfile-1.0.9.tar.gz" "libxkbfile-1.0.9"

# xkeyboard-config 2.23.1
build_pkg "https://www.x.org/archive/individual/data/xkeyboard-config/xkeyboard-config-2.23.1.tar.bz2" "xkeyboard-config-2.23.1"

echo ""
echo "====================================================="
echo "Build Complete: x11 stack"
echo "Prefix: $INSTALL_PREFIX"
echo "====================================================="