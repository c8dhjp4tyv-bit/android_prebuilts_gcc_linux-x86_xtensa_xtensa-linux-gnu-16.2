#!/bin/bash
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Rebuild the tools in this directory from the archives in SOURCES.
#
# Usage: build.sh <directory with the archives> <new work directory>
#
# The compiler, the C library and m4 come from the Android tree. The result does
# not depend on the directories.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
top=${ANDROID_BUILD_TOP:-$(cd "$here/../../../../.." && pwd)}
archives=$(cd "$1" && pwd)
mkdir "$2"
work=$(cd "$2" && pwd)
jobs=${JOBS:-$(nproc)}

target=xtensa-linux-gnu
clang=$top/prebuilts/clang/host/linux-x86/clang-r596125/bin
glibc=$top/prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8

(cd "$archives" && sha256sum --check --strict "$here/SOURCES")

cd "$work"
for archive in $(cut -c 67- "$here/SOURCES"); do
    tar -xf "$archives/$archive"
done
for dir in binutils-2.47 gcc-16.2.0; do
    patch -d $dir -p1 < "$here/little-endian.patch"
done
ln -s ../gmp-6.3.0 gcc-16.2.0/gmp
ln -s ../mpfr-4.2.2 gcc-16.2.0/mpfr
ln -s ../mpc-1.3.1 gcc-16.2.0/mpc

export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=0
libs=$glibc/lib/gcc/x86_64-linux/4.8.3

# Wrappers, because cc1 contains a checksum of the names of its compiler.
mkdir bin
for tool in clang clang++; do
    cat > bin/host-$tool <<EOF
#!/bin/sh
exec $clang/$tool --sysroot=$glibc/sysroot --gcc-toolchain=$glibc \\
    -B$libs -L$libs -L$glibc/x86_64-linux/lib64 -fuse-ld=lld \\
    -Wno-everything "\$@"
EOF
    chmod +x bin/host-$tool
done
export PATH=$work/bin:$PATH
export CC=host-clang CXX="host-clang++ -stdlib=libc++"
export AR=$clang/llvm-ar RANLIB=$clang/llvm-ranlib NM=$clang/llvm-nm
export CFLAGS=-O2 CXXFLAGS=-O2
export LDFLAGS="-static-libgcc -static-libstdc++ -Wl,--build-id=none"
export M4=$top/prebuilts/build-tools/linux-x86/bin/m4 MAKEINFO=true

common=(--prefix=/toolchain --build=x86_64-linux-gnu --host=x86_64-linux-gnu
    --target=$target --disable-nls --disable-shared --disable-werror
    --disable-multilib --without-zstd --enable-deterministic-archives)

mkdir build-binutils build-gcc
(
    cd build-binutils
    ../binutils-2.47/configure "${common[@]}" --disable-gdb --disable-gprof \
        --disable-gprofng --disable-plugins --disable-sim
    make -j"$jobs" all-binutils all-gas all-ld
    make DESTDIR="$work/install" install-binutils install-gas install-ld
)
export PATH=$work/install/toolchain/bin:$PATH
(
    cd build-gcc
    ../gcc-16.2.0/configure "${common[@]}" --enable-languages=c \
        --disable-bootstrap --disable-lto --disable-plugin --disable-threads \
        --disable-libssp --without-headers --with-newlib --without-isl \
        --enable-checking=release --with-gcc-major-version-only
    make -j"$jobs" all-gcc
    make DESTDIR="$work/install" install-gcc
)

files=(bin/$target-gcc bin/$target-ld bin/$target-readelf
    libexec/gcc/$target/16/cc1 $target/bin/as)
for file in "${files[@]}"; do
    install -D -m 755 "$work/install/toolchain/$file" "$here/$file"
    "$clang/llvm-strip" "$here/$file"
done

# The headers that belong to the compiler, for example stddef.h.
include=lib/gcc/$target/16/include
mkdir -p "$here/$include"
cp "$work/install/toolchain/$include"/*.h "$here/$include/"
