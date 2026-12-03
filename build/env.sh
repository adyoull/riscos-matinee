# env.sh - where the build finds its tools and libraries (sourced by
# build.sh and package.sh). Each can be set from outside.
TOP=${TOP:-$(cd "$(dirname "$0")/.." && pwd)}
# The toolchain: riscos-crossdev's (RISCOS_TOOLCHAIN, as its container
# image and `make prebuilt` set it: GCCSDK GCC 10.2 with riscos-unixlib),
# else a GCCSDK environment in ~/gccsdk/env.
GCCSDK_ENV=${GCCSDK_ENV:-${RISCOS_TOOLCHAIN:-$HOME/gccsdk/env}}
CROSS=${CROSS:-$GCCSDK_ENV/bin/arm-riscos-gnueabihf-}
if [ -z "$ELF2AIF" ] && [ -x "$GCCSDK_ENV/bin/elf2aif" ]; then
  ELF2AIF=$GCCSDK_ENV/bin/elf2aif
fi
ELF2AIF=${ELF2AIF:-elf2aif}

# The devkits Matinee is built with: the releases .riscos-deps names, each
# downloaded by build/fetch-devkits.sh into $DL and checked by sha256.
# ci/riscos-deps-hook.sh moves these lines when a new release comes.
FFDEV_VER=5.1.10-riscos24
FFDEV_SHA256=0b368c247f9b724cc17bd4af04190f892ea740100f21f282d0464d9f6828bfa4
MESADEV_VER=20.3.5-27
MESADEV_SHA256=efb299ac8e3a973f2d0fe437df505e879fc913c6e0282c541bd111909abe381c
DL=${DL:-$TOP/build/dl}
# riscos-ffmpeg's devkit: FFmpeg's libraries, Reel's player core (reelcore)
# and ReelHWAccel's vcdec and hevcdec
FFDEV=${FFDEV:-$DL/riscos-ffmpeg-devkit-$FFDEV_VER}
# riscos-mesa's devkit (zlib): riscos-crossdev's, if it's the same release,
# else the one downloaded
if [ -z "$MESADEV" ] && [ -n "$RISCOS_DEVKIT" ] &&
   grep -qx "riscos-mesa devkit $MESADEV_VER" "$RISCOS_DEVKIT/VERSION" 2>/dev/null; then
  MESADEV=$RISCOS_DEVKIT
fi
MESADEV=${MESADEV:-$DL/riscos-mesa-devkit-$MESADEV_VER}

OUT=${OUT:-$TOP/build/out}
DIST=${DIST:-$TOP/dist}
VERSION=$(sed -n 's/^#define MATINEE_VERSION *"\(.*\)"/\1/p' "$TOP/src/version.h")
