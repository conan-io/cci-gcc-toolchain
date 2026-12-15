#!/bin/bash

# Download systemd source archive
wget https://github.com/systemd/systemd/archive/refs/tags/v249.tar.gz

# Extract the archive
tar -xzf v249.tar.gz

# Find and copy libudev.h to the target directory
find systemd-249 -name "libudev.h" -exec cp {} /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/include/ \;

# Clean up
rm -rf v249.tar.gz systemd-249

cd /root/builder/udev/
grep -v 'Undefined: true' libudev.ifs > libudev_clean.ifs
llvm-ifs-19 libudev_clean.ifs --output-elf=/opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/lib/libudev.so.1.7.2
ln -s libudev.so.1.7.2 /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/lib/libudev.so.1
ln -s libudev.so.1 /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/lib/libudev.so

cp libudev.pc /opt/cci/gcc13/x86_64-linux-gnu/x86_64-linux-gnu/sysroot/usr/lib/pkgconfig/