# Xtensa toolchain

GCC 16.2.0 and binutils 2.47 for bare-metal Xtensa code, C only and without
libraries. It builds firmware for little-endian Xtensa processors, for example
`external/open-vcn`.

These are GNU releases with one change: `little-endian.patch` sets the byte
order of the default processor. `SOURCES` lists the archives with their
SHA-256 sums:

- https://ftp.gnu.org/gnu/gcc/gcc-16.2.0/
- https://ftp.gnu.org/gnu/binutils/
- https://gcc.gnu.org/pub/gcc/infrastructure/ (gmp, mpfr, mpc)

To rebuild, put the archives in one directory and run:

    ./build.sh <directory with the archives> <new work directory>

The compiler, the C library and m4 come from the prebuilts of the Android
tree; make, tar and the usual shell tools from the build machine. The same
archives give the same files again, whatever the directories are.

The tools need glibc 2.17 or later and nothing else.

## License

GCC and binutils are GPL-3.0-or-later (`COPYING3`). The compiler contains gmp,
mpfr and mpc, which are LGPL-3.0-or-later (`COPYING3.LIB`). GCC's own headers
have the GCC Runtime Library Exception (`COPYING.RUNTIME`).

The archives above and `little-endian.patch` are the complete source of the
tools, and `build.sh` shows how they were built.
