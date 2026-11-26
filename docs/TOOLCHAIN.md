# Toolchain, dependencies and building

## The toolchain: riscos-crossdev 1.14 (GCCSDK GCC 10.2, UnixLib 5.0.3.12)

Matinee is built with riscos-crossdev's GCCSDK GCC 10.2 cross-compiler
(`arm-riscos-gnueabihf-`), the version `.riscos-deps` names: on GitHub in its container
image `ghcr.io/adyoull/riscos-crossdev:<version>`, which sets `RISCOS_TOOLCHAIN` and
`RCD_DIR`; on your own machine, a checkout of riscos-crossdev at that tag with `make
prebuilt` (or `toolchain/install-prebuilt.sh` with the release's tarball), then
`RISCOS_TOOLCHAIN=<checkout>/toolchain/env RCD_DIR=<checkout>`. Without
`RISCOS_TOOLCHAIN`, `build/env.sh` falls back to `~/gccsdk/env`.

- **From 0.1.2-test5: riscos-crossdev 1.14**, whose toolchain has **UnixLib 5.0.3.12**
  (`riscos-crossdev-toolchain-1.14-x86_64-linux.tar.xz`, sha256
  `4ab92cf36c28c86922dcee718bf0ec1df469a88e7c8c85337d7ac633188260ff`; its
  `libunixlib.a` has the same code as riscos-unixlib's own v5.0.3.12 library). 5.0.3.12's
  data is word-aligned: a program linked with 5.0.3.11 or earlier UnixLib could abort with
  "abort on data transfer" before `main` on a Pi, depending only on the link. It also
  brings 5.0.3.4 to 5.0.3.11's fixes: `thread_local` one per thread, semaphores, POSIX
  group and password lookups, first-touch stack faults in `memcpy`/`setjmp`, faster
  strings. `sysconf(_SC_NPROCESSORS_ONLN)` is now 1 (it was 2048). No header, struct or
  argument changes for Matinee or its devkits: they only needed relinking.
- 0.1.2-test1 to test4: riscos-crossdev 1.8.1/1.8.2's toolchain (1.4's tarball, UnixLib
  5.0.3.3). 0.1.0-test34 to 0.1.1: UnixLib 5.0.3.3 in riscos-warzone2100's GCCSDK
  toolchain (`~/gccsdk/env`); 5.0.3.2 for test28 to test33, 5.0.3.1 for test18 to test27,
  pre-release rc8 for test17, 5.0.2 before.

`build/build.sh` checks the result:

- `tools/check-unixlib.sh` fails if the program wasn't linked with UnixLib 5.0.3.11 or
  later: the 640-byte pthread block, `__exit_status` (5.0.3.1), `__pthread_held_wait`
  (5.0.3.3), `__pthread_emutls_needs` and `__pthread_vfp_main_context` (5.0.3.11).
- With `RCD_DIR` set, riscos-crossdev's `checks/check-all.sh` on the unstripped ELF:
  among others `check-data-align.py`, which is what tells 5.0.3.12's aligned data from
  5.0.3.11's (their symbols are the same), and the stack probes, FPU and UnixLib checks.

PThreadTicker (UnixLib's thread timer module, in `!Matinee`) is 0.04, as the 1.14
toolchain carries it (`third_party/pthreadticker/SOURCE.md`).

### Mixed linking (shared libraries): not used

riscos-crossdev 1.11 and later can link a "mixed" program: an ELF that loads shared
libraries through `!SharedLibs`' ld-riscos, such as riscos-mesa's `!MesaLibs` (OSMesa,
EGL, GLU, freeglut, SDL2, OpenAL, MesaGPU). Matinee doesn't use any of those: it draws
with the Wimp, plays through reelcore, sends sound to SharedSoundBuffer (SDL's audio
calls are answered by `src/sdlstub.c`) and takes only zlib from riscos-mesa's devkit,
which `!MesaLibs` doesn't export (it's hidden inside `libOSMesa.so`). Its bulk is
FFmpeg, reelcore and the codecs (26 MB), and riscos-ffmpeg publishes those only as
static libraries. A mixed Matinee would need `!SharedLibs` and `!MesaLibs` installed
and load nothing from them, so it stays a static AIF. It becomes worth it if
riscos-ffmpeg ships its libraries as `.so` files (Reel, ReelEGL and Matinee would share
them), or if Matinee comes to draw through EGL.

### Checksums (sha256)

| File | sha256 |
|---|---|
| cJSON-1.7.18 tarball (codeload v1.7.18) | 3aa806844a03442c00769b83e99970be70fbef03735ff898f4811dd03b9f5ee5 |
| riscos-crossdev 1.14 toolchain tarball | 4ab92cf36c28c86922dcee718bf0ec1df469a88e7c8c85337d7ac633188260ff |
| UnixLib 5.0.3.12 `PThreadTicker-0.04.zip` | a753bd9f144067f5ce40c75c8b0103d5156e317131adf147034857633cdb8f26 |

## Devkits (release assets)

`build/build.sh` downloads the two devkits `build/env.sh` names (`FFDEV_VER`,
`MESADEV_VER`) from their GitHub releases into `build/dl/`, checks each against its
sha256 there, and unpacks it; riscos-crossdev's riscos-mesa devkit is used instead when
it's the same release. Set `FFDEV` and `MESADEV` to use others. When riscos-ffmpeg or
riscos-mesa makes a release, GitHub's daily `riscos-deps-update.yml` opens a pull request
moving `.riscos-deps` and these lines (`ci/riscos-deps-hook.sh`).

- From 0.1.2-test5: riscos-ffmpeg devkit `5.1.10-riscos24` (sha256
  `0b368c247f9b724cc17bd4af04190f892ea740100f21f282d0464d9f6828bfa4`; Reel 0.1.31's
  reelcore; GitHub's daily update moved it in) and riscos-mesa devkit `20.3.5-23` (sha256
  `fc8e190e4870bedf82c085bca3267f197117c07a4ab2c3f57def8a8404403609`; zlib only).
  riscos-crossdev 1.14's image carries riscos-mesa 20.3.5-18, so the build downloads 23.
  Tests use riscos-ffmpeg's sources at `v5.1.10-riscos24` (`REEL_SRC`).
- 0.1.2-test4: riscos-ffmpeg devkit `5.1.10-riscos23` (sha256
  `1aefaa47169814b6b0301b30111b8f1542265e60feb80d0d23c547b1052dfe0d`; Reel 0.1.29's
  reelcore, ReelHWAccel devkit 0.2.18; adds `reelcore_hw_close_all()`, which Matinee calls on
  a crash) and riscos-mesa devkit `20.3.5-16`, then `20.3.5-17` (zlib only). Tests use riscos-ffmpeg's sources
  at `v5.1.10-riscos23` (`REEL_SRC`).
- 0.1.2-test1 to test3: riscos-ffmpeg devkit `5.1.10-riscos22` (sha256
  `bc6f16afadced0f1aec7398a8a1792afa3332a4b33e30cd9993b0df25e285c65`; Reel 0.1.28's
  reelcore, ReelHWAccel devkit 0.2.15) and riscos-mesa devkit `20.3.5-16` (sha256
  `069de4126d43b055d9712325d5727e336c03ce084ad87a495ccff79ed26956a4`). Tests use
  riscos-ffmpeg's sources at `v5.1.10-riscos22` (`REEL_SRC`).

Earlier:

- `riscos-ffmpeg/releases/download/v5.1.10-riscos20/riscos-ffmpeg-devkit-5.1.10-riscos20.tgz`
  (sha256 `1ad89f8670f72ebcb3e7484ea695e3ec35612255c30cc44f5329aa298e761167`), used from
  test35: the riscos20 release (commit `61ff56a`, tags `v5.1.10-riscos20` and `reel-0.1.27`):
  riscos19's code relinked with UnixLib 5.0.3.3 (FFmpeg rebuilt for `LLONG_MIN`). Headers
  the same as riscos19's but the version. Tests use its sources at that tag (`REEL_SRC`).
- `riscos-mesa/releases/download/v20.3.5-14/riscos-mesa-devkit-20.3.5-14.tgz` (sha256
  `3c3c9bb0bd65b62bb7a58fda5a213a0683c2b8cb8687ca6c267bbf2f9b4588e4`), from test35: its libz
  (the release's NEON texturing and GLSL JIT aren't in what Matinee links; built with
  UnixLib 5.0.3.3).
- `riscos-ffmpeg/releases/download/v5.1.10-riscos19/riscos-ffmpeg-devkit-5.1.10-riscos19.tgz`
  (sha256 `f416ba9f6c5be9c79f619f81692b15a82b6fd7f9e86bd25613fec30bd53a6c65`), used from
  test33: the riscos19 release (commit `b3a6e24`, tags `v5.1.10-riscos19` and `reel-0.1.26`):
  Reel 0.1.26's reelcore, opt1-opt12 (the HEVC block kept up with at 4K, its pictures
  converted while it works on the next, the layers' rectangle in cached memory) and its
  review's fixes (the hardware fallback resets skipping, idle only while the next picture is
  due). The API only grew (more stats), so Matinee only needed relinking. Tests use its
  sources at that tag (`REEL_SRC`).
- `riscos-ffmpeg-devkit-5.1.10-riscos18-opt9.tgz` (sha256
  `1726975b6827898acdc78a978af18841d56db419c0fed0764b1d72743f87bebd`), used from test30:
  riscos-ffmpeg `ae81fed` (its opt9 test build, dist/r96, on the v5.1.10-riscos18 release
  `9621eb6`: Reel 0.1.25's reelcore with opt1-opt9 — HEVC default weights, VP9/AV1
  skipping, 10-bit narrowed in NEON, the HEVC block's pictures converted once and kept up
  with by a clock slip and by skipping non-reference pictures, ReelHWAccel devkit 0.2.11;
  riscos-mesa devkit 20.3.5-12 for its deps). Built here from source with its own scripts
  (`build-deps.sh`, `RECONFIGURE=1 build-ffmpeg.sh`, `build-apps.sh`,
  `REEL_VERSION=0.1.25-opt9 package.sh 5.1.10-riscos18-opt9`) on a fresh src/ and stage/;
  its package step wants UnixLib 5.0.3.1's library installed, so 5.0.3.1 was put back for
  it (the libraries were compiled with 5.0.3.2's headers, whose only change is
  `LLONG_MIN`). Switch to riscos-ffmpeg's own devkit when it releases these.
- `riscos-mesa/releases/download/v20.3.5-13/riscos-mesa-devkit-20.3.5-13.tgz` (sha256
  `329dc543eaea3449d5e1ed1a7b9714b6d2af85612353b92f296562ad2210317e`), from test30: its libz.

- `riscos-ffmpeg/releases/download/v5.1.10-riscos17/riscos-ffmpeg-devkit-5.1.10-riscos17.tgz`
  (sha256 `83089de546b576fac83137558d3be5d620ac43b7965933eea97db1901b11e792`), used from
  test28: the riscos17 release (commit `2acad6a`, Reel 0.1.24's reelcore): h264_vchiq,
  hevc_hwdec with ReelHWAccel devkit 0.2.8 (the HEVC block's pictures converted once,
  straight into the overlay: `hevcdec_frame_to_i420_half` is linked), libvcdec.a and
  libhevcdec.a. Link `-lvcdec -lhevcdec` after `-lavcodec`. Its libraries were built with
  UnixLib 5.0.3.1.
- `riscos-mesa/releases/download/v20.3.5-11/riscos-mesa-devkit-20.3.5-11.tgz` (sha256
  `c89123ceb27870f8eea29b20d0639e51075df2176ea9bd4aeb6923d29d8ed8ea`), from test28: only its
  `libz.a` (the same zlib.h as -8's; the library rebuilt).

- `riscos-ffmpeg-devkit-5.1.10-riscos16-hevc2.tgz` (sha256
  `8209aadff6177bcae951c7eb44483aa71eefc3114053a8f18bb8658ba761eb00`), used from test26:
  riscos-ffmpeg `856b84b` (its test build r80, "hevc2": patch 0023 hevc_hwdec, HEVC on the
  Pi 4's HEVC block, with ReelHWAccel devkit 0.2.7, sha256 `c65b8ac5…`, hevcdec 0.1.8 and
  vcdec 0.4.2, in its `third_party/reelhwaccel`; reelcore with hevc_hwdec and drop_before).
  Built with its own scripts from a fresh FFmpeg tree (`RECONFIGURE=1 build/build-ffmpeg.sh`,
  `build/build-apps.sh`, `REEL_VERSION=0.1.23-hevc2 build/package.sh
  5.1.10-riscos16-hevc2`). Link `-lvcdec -lhevcdec` after `-lavcodec`. Not a release:
  switch to riscos-ffmpeg's own devkit once it publishes one with hevc_hwdec.
- `riscos-ffmpeg-devkit-5.1.10-riscos16-vcdec042.tgz` (sha256
  `3afb1bad1d5724c262e65e15b1c0fdcc7ab475859d308b5a2af0861c3dac0f68`), used for test24 and test25:
  riscos-ffmpeg's v5.1.10-riscos16 tree (`21a1046`) with its `third_party/reelhwaccel`
  `vcdec.h` and `libvcdec.a` replaced by ReelHWAccel devkit 0.2.4's (sha256 `8876f366…`,
  `ReelHWAccel/dist/r26`: vcdec 0.4.2, whose contiguous pools never include the program's
  page at &8000; taking it made RISC OS move the program, ARMEABISupport 1.08 kept a stale
  record, and a later program could stop with "EMT trap, code 6"). h264_vchiq's patch is
  the same (0.2.4's differs only in its licence header). Built with riscos-ffmpeg's own
  scripts (`RECONFIGURE=1 build/build-ffmpeg.sh`, `build/build-apps.sh`,
  `REEL_VERSION=0.1.23-vcdec042 build/package.sh 5.1.10-riscos16-vcdec042`; deps as for
  test22). Not a riscos-ffmpeg release: switch to theirs once they adopt 0.2.4.
- `riscos-ffmpeg/releases/download/v5.1.10-riscos16/riscos-ffmpeg-devkit-5.1.10-riscos16.tgz`
  (sha256 `6d7ab4fb886e3dc42646678476ac530beaaa9972025f0f61365479a7095be8b9`): FFmpeg
  5.1.10-riscos16 with `h264_vchiq`, ReelHWAccel's `libvcdec.a` (devkit 0.2.1, vcdec
  0.4.1; GPL version 2: its licence is `Licences/ReelHWAccel`, packaged with Matinee),
  and Reel 0.1.23's `libreelcore.a`. Link `-lvcdec` after `-lavcodec`. Used from test23.
- test22 used `riscos-ffmpeg-devkit-5.1.10-riscos15-vc4.tgz` (sha256
  `dd2d7cd3d6a90e2b0495423784dd8f0fc3b5dee27c454dd9ce06656c15122b0b`), the same code
  before the release: built from riscos-ffmpeg's main at `8a828f4` (riscos15, Reel 0.1.22,
  riscos-reelhwaccel devkit 0.2.1 in its `third_party/reelhwaccel`) with its own
  scripts: `build/build-deps.sh`, `build/build-ffmpeg.sh`, `build/build-apps.sh`, then
  `REEL_VERSION=0.1.22-vc4 build/package.sh 5.1.10-riscos15-vc4` (GCCSDK GCC 10.2 with
  UnixLib 5.0.3.1; `DEVKIT` = riscos-mesa's 20.3.5-8 devkit; meson for dav1d). It has
  libavformat and the rest with AcornSSL https and `h264_vchiq`, `libvcdec.a` (H.264
  on the Pi's VideoCore: link `-lvcdec` after `-lavcodec`), and `libreelcore.a` with
  `reelcore.h` (Reel 0.1.22's: the VideoCore first for H.264, `REELCORE_NO_VIDEOCORE`,
  `ReelCoreStats.decoder`). When riscos-ffmpeg publishes its riscos15 devkit, use that.
  test21 and earlier used the v5.1.10-riscos14 release (sha256 `074585cd…`).
- `riscos-mesa/releases/download/v20.3.5-8/riscos-mesa-devkit-20.3.5-8.tgz`: libz now,
  and libEGL and libOSMesa for a later embedded ReelEGL.
- `riscos-ffmpeg/releases/download/reel-0.1.20/Reel-0.1.20.zip`: the players, for testing
  on the Pi.

## Building

```
GCCSDK_ENV=~/gccsdk/env ELF2AIF=path/to/elf2aif build/build.sh
build/package.sh
```

`build/build.sh` compiles `src/*.c` and cJSON with `-O2 -march=armv7-a
-mfpu=neon-vfpv3 -mfloat-abi=hard -fstack-clash-protection -D_FILE_OFFSET_BITS=64`. It
links them statically with reelcore, libavfilter, libpostproc, libavformat, libavcodec,
libswresample, libswscale, libavutil, the codec libraries (dav1d, x264, LAME, Opus,
Vorbis, Ogg) and zlib. The codec libraries are there because libavformat pulls in its
format list (its file protocol checks names against every format). SDL2 isn't linked: reelcore's
calls to SDL's audio are answered by `src/sdlstub.c`.

The results, in `build/out/`:

- `matinee_g`: the ELF with debug information. Keep it for `addr2line` on crash
  addresses, and don't ship it. UnixLib's debug information holds its build
  path.
- `!RunImage,ff8`: the AIF.

Then it checks three things:

- no big stack frame goes unprobed;
- UnixLib 5.0.3.1 was linked;
- no build path or unwanted name is in `!RunImage`.

`build/package.sh` makes `dist/Matinee-<version>.zip`, with RISC OS filetypes. It holds
`!Matinee` with `!RunImage`, `!Sprites` (`tools/mksprites.py`), `PThrTicker` (its sha256
is checked), the licences and the source. It stops if two names differ only in case.

Build in a directory whose path holds nothing personal (such as `/build/riscos-matinee`):
paths can end up in objects.

## Host tests

```
sudo apt install gcc pkg-config libavformat-dev python3 gcc-arm-linux-gnueabihf libc6-dev-armhf-cross qemu-user
tests/host/run.sh
tests/host/mutate.sh
```

riscos-ffmpeg's source at `FFDEV_VER` is downloaded into `build/dl/` (only `player/` and
`reelcore/`; `tests/host/fetch-reel-src.sh`) unless `REEL_SRC` names a checkout at that
release. `qemu-arm-aligntrap` (riscos-crossdev's, on `PATH` in its image) is used if it's
there, else `qemu-arm`; `QEMU=` chooses another. GitHub runs `run.sh` after every build,
with `PACKAGES: "libavformat-dev"` in the workflows (the image hasn't FFmpeg's host
libraries).

ui_test draws its fake windows' text with riscos-ffmpeg's `reelcore/panel_font.h` (from
that source, which also gives `reelcore.h`), and leaves `signin.ppm`, `browser.ppm`,
`details.ppm`, `player.ppm` and `upnext.ppm` in `OUT`. It links
`tests/host/fake_reelcore.c` in place of reelcore. fakeplex.py is a fake Jellyfin server
as well as a fake Plex one (Jellyfin's paths start with a capital letter); ui_test's
third run uses it and leaves `signin-jellyfin.ppm` and `details-jellyfin.ppm`.

`PROFILE=1` makes ui_test print, for each picture it saves (and for 1.2 s of playing),
the SWIs called and how often, the smooth shapes made and the text widths measured: a
quick way to see what a change costs a redraw.

`QEMU` is optional. riscos-ffmpeg's patched qemu (`tools-bin/qemu-arm-aligntrap`) also
traps unaligned accesses in the program's own code, as RISC OS does. The plain
`qemu-arm` runs the test without that.
