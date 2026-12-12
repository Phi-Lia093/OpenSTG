#!/bin/bash
# Build th07 for 32-bit Windows with MinGW, and assemble build/run/.
#
#   bash tools/build_mingw32.sh              # configure + build + assemble
#   bash tools/build_mingw32.sh --deps       # also rebuild SDL, Lua and thdat first
#   bash tools/build_mingw32.sh --clean      # wipe build/mingw32 first
#
# Run this from an MSYS2 MINGW32 shell (or with /mingw32/bin ahead of /usr/bin, which this
# script arranges itself). It produces build/run/ containing the executable and the data it
# reads.
#
# Why 32-bit, and why these pieces:
#
#   * MSYS2's mingw32 repository has no SDL3 at all, and upstream ships no prebuilt 32-bit
#     package, so SDL3/SDL3_image/SDL3_ttf are built from source by .tools/build_sdl32.sh.
#   * Lua is not packaged for mingw32 either; .tools/build_lua32.sh compiles it.
#   * The game data lives in th07.dat, which .tools/thdat.exe unpacks. thdat is built from
#     the thtk sources by .tools/build_thdat.sh.
#
# The program in src/ contains no Windows API: window, input, files, audio and the OpenGL
# entry points all come from SDL. The one platform-dependent line is the calling convention
# in src/render/GL.hpp, which is a declaration and not a call into the OS.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

export PATH=/mingw32/bin:/usr/bin:$PATH

BUILD=$ROOT/build/mingw32
STAGE=$ROOT/.tools/static
TOOLS=$ROOT/.tools

# MSYS2 hands CMake a POSIX path for its own Python, which the Ninja commands (run through
# cmd.exe) cannot resolve. A native interpreter is used for the embed step instead.
PYTHON_EXE=${TH07_PYTHON:-}
if [ -z "$PYTHON_EXE" ]; then
  for candidate in \
    "/c/Users/$USERNAME/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/python/python.exe" \
    "/c/Program Files/Python313/python.exe" \
    "/c/Program Files/Python312/python.exe" \
    "/c/Program Files/Python311/python.exe"; do
    if [ -f "$candidate" ]; then
      PYTHON_EXE=$(cygpath -w "$candidate")
      break
    fi
  done
fi
if [ -z "$PYTHON_EXE" ]; then
  echo "no native Python found; set TH07_PYTHON to python.exe"
  exit 1
fi

DO_DEPS=0
DO_CLEAN=0
for arg in "$@"; do
  case "$arg" in
    --deps)  DO_DEPS=1 ;;
    --clean) DO_CLEAN=1 ;;
    *) echo "unknown argument: $arg"; exit 1 ;;
  esac
done

if [ "$DO_DEPS" = 1 ]; then
  echo "########## dependencies ##########"
  bash "$ROOT/tools/build_sdl32.sh"
  bash "$ROOT/tools/build_lua32.sh"
  bash "$ROOT/tools/build_thdat.sh"
fi

for f in "$STAGE/lib/libSDL3.a" "$STAGE/lib/libSDL3_image.a" \
         "$STAGE/lib/libSDL3_ttf.a" "$STAGE/lib/liblua54.a"; do
  if [ ! -f "$f" ]; then
    echo "missing static library: $f"
    echo "Run: bash tools/build_mingw32.sh --deps"
    exit 1
  fi
done
if [ ! -f "$TOOLS/thtk-bin/thdat.exe" ]; then
  echo "missing thdat: $TOOLS/thtk-bin/thdat.exe"
  echo "Run: bash tools/build_mingw32.sh --deps"
  exit 1
fi

if [ "$DO_CLEAN" = 1 ]; then
  rm -rf "$BUILD"
fi

echo "########## configure ##########"
cmake -S "$ROOT" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_COMPILER=i686-w64-mingw32-g++ \
  -DPython3_EXECUTABLE="$PYTHON_EXE"

echo "########## build ##########"
cmake --build "$BUILD"

echo "########## extract ##########"
ARCHIVE=$TOOLS/th07.archive
if [ ! -d "$ARCHIVE" ]; then
  mkdir -p "$ARCHIVE"
  ( cd "$ARCHIVE" && "$TOOLS/thtk-bin/thdat.exe" -x 7 "$TOOLS/th07.dat" > /dev/null )
  echo "extracted $(find "$ARCHIVE" -type f | wc -l) files"
fi

echo "########## assemble ##########"
bash "$ROOT/tools/assemble_run.sh" "$BUILD/th07.exe"
