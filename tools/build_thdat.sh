#!/bin/bash
# Build thdat, the archive extractor, as a 64-bit Windows binary.
#
#   bash tools/build_thdat.sh
#
# The game's original data lives in th07.dat, a PBG4 archive, and thdat from the Touhou
# Toolkit is what unpacks it. The full thtk build wants bison for thanm, which extracting
# does not need, so thdat and the two libraries it uses are compiled directly.
#
# Two upstream assumptions do not hold under MinGW; tools/thtk_mingw_compat.h and
# tools/thtk_config.h stand in for what the thtk CMake project would otherwise provide.
#
#   * util/util.h and thtk/util.h share the include guard UTIL_H_, so the library directory
#     must be searched before thtk/ or the declarations are lost.
#   * _get_osfhandle is declared in <io.h> only inside the _POSIX area, and _fread_nolock /
#     _fwrite_nolock are MSVC-only.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TK=$ROOT/.tools/src/thtk
OUT=$ROOT/.tools/thtk-bin
BUILD=$ROOT/.tools/thtk-build

case "${MSYSTEM:-}" in
  UCRT64)  PREFIX=/ucrt64 ;;
  MINGW64) PREFIX=/mingw64 ;;
  *)       PREFIX=/ucrt64 ;;
esac
export PATH=$PREFIX/bin:/usr/bin:$PATH

CC=${CC:-gcc}

if [ ! -f "$TK/thdat/thdat.c" ]; then
  echo "missing thtk source: $TK"
  echo "Run: bash tools/fetch_sources.sh"
  exit 1
fi

rm -rf "$BUILD"
mkdir -p "$OUT" "$BUILD"

cp "$ROOT/tools/thtk_config.h" "$BUILD/config.h"

CFLAGS="-O2 -std=gnu11 -w -D_GNU_SOURCE \
  -include $ROOT/tools/thtk_mingw_compat.h \
  -I$BUILD -I$TK/util -I$TK/thtk -I$TK"

# The library sources, as listed by thtk/CMakeLists.txt and util/CMakeLists.txt.
THTK_SRCS="bits.c error.c io.c thcrypt.c thcrypt105.c rng_mt.c thdat.c thdat02.c thdat06.c \
           thdat08.c thdat95.c thdat105.c thlzss.c thrle.c detect.c match.c"
UTIL_SRCS="file.c list.c program.c util.c value.c mygetopt.c seqmap.c path.c cp932.c"

echo "== compiling"
objects=()
for f in $THTK_SRCS; do
  "$CC" $CFLAGS -c "$TK/thtk/$f" -o "$BUILD/thtk_${f%.c}.o"
  objects+=("$BUILD/thtk_${f%.c}.o")
done
for f in $UTIL_SRCS; do
  "$CC" $CFLAGS -c "$TK/util/$f" -o "$BUILD/util_${f%.c}.o"
  objects+=("$BUILD/util_${f%.c}.o")
done
"$CC" $CFLAGS -c "$TK/thdat/thdat.c" -o "$BUILD/thdat_main.o"
objects+=("$BUILD/thdat_main.o")

echo "== linking"
"$CC" -o "$OUT/thdat.exe" "${objects[@]}" -static -static-libgcc
echo "built: $(ls -lh "$OUT/thdat.exe" | awk '{print $5}')"
