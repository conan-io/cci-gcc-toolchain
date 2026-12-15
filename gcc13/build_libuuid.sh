#!/bin/bash

set -e

SYSROOT="/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot"
INSTALL_PREFIX="/usr"
BUILD_DIR="/tmp/uuid-build"
PARALLEL_JOBS=$(nproc)

mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

# Download util-linux source
wget https://www.kernel.org/pub/linux/utils/util-linux/v2.37/util-linux-2.37.2.tar.gz

# Extract the tarball
tar -xzf util-linux-2.37.2.tar.gz

# Change to the source directory
cd util-linux-2.37.2

# Configure with libuuid only
./configure --disable-all-programs --enable-libuuid --prefix="$INSTALL_PREFIX"

# Build
make -j"$PARALLEL_JOBS"

# Install
make install DESTDIR="$SYSROOT"
rm ${SYSROOT}${INSTALL_PREFIX}/lib/lib*.la || true