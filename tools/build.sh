#!/bin/bash
# Build th07 for 64-bit Windows and assemble build/run/.
#
#   bash tools/build.sh              # configure + build + extract + assemble
#   bash tools/build.sh --deps       # also rebuild SDL_image, SDL_ttf, Lua and thdat
#   bash tools/build.sh --clean      # wipe build/x64 first
#
# Run this from an MSYS2 UCRT64 shell (or with /ucrt64/bin ahead of /usr/bin, which this
# script arranges itself).
#
# What has to exist before the build:
#
#   * MSYS2 UCRT64 gcc:          pacman -S --needed mingw-w64-ucrt-x86_64-gcc
#   * SDL3 static archive:       pacman -S --needed mingw-w64-ucrt-x86_64-sdl3
#   * the local static archives  .tools/static (built by --deps from .tools/src)
#   * the game's original data   .tools/th07.dat
#   * a native Windows Python    found automatically, or set TH07_PYTHON
#
# The program in src/ contains no Windows API: window, input, files, audio and the OpenGL
# entry points all come from SDL. The one platform-dependent line is the calling convention
# declaration in src/render/GL.hpp; it is a declaration, not a call into the OS.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

case "${MSYSTEM:-}" in
  UCRT64)  PREFIX=/ucrt64 ;;
  MINGW64) PREFIX=/mingw64 ;;
  *)       PREFIX=/ucrt64 ;;
esac
PREFIX_WIN=$(cygpath -m "$PREFIX")

export PATH=$PREFIX/bin:/usr/bin:$PATH

BUILD=$ROOT/build/x64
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

for tool in cmake ninja gcc g++; do
  if ! command -v "$tool" > /dev/null 2>&1; then
    echo "missing tool: $tool (run this from an MSYS2 UCRT64 shell)"
    exit 1
  fi
done

if [ ! -f "$PREFIX/lib/libSDL3.a" ]; then
  echo "missing SDL3 static archive: $PREFIX/lib/libSDL3.a"
  echo "Run: pacman -S --needed mingw-w64-ucrt-x86_64-sdl3"
  exit 1
fi

if [ "$DO_DEPS" = 1 ]; then
  echo "########## dependencies ##########"
  bash "$ROOT/tools/build_sdl_extras.sh"
  bash "$ROOT/tools/build_lua.sh"
  bash "$ROOT/tools/build_thdat.sh"
fi

for f in "$STAGE/lib/libSDL3_image.a" "$STAGE/lib/libSDL3_ttf.a" \
         "$STAGE/lib/libfreetype.a" "$STAGE/lib/liblua54.a"; do
  if [ ! -f "$f" ]; then
    echo "missing static library: $f"
    echo "Run: bash tools/build.sh --deps"
    exit 1
  fi
done
if [ ! -f "$TOOLS/thtk-bin/thdat.exe" ]; then
  echo "missing thdat: $TOOLS/thtk-bin/thdat.exe"
  echo "Run: bash tools/build.sh --deps"
  exit 1
fi

if [ "$DO_CLEAN" = 1 ]; then
  rm -rf "$BUILD"
fi

echo "########## configure ##########"
cmake -S "$ROOT" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER="$PREFIX_WIN/bin/gcc.exe" \
  -DCMAKE_CXX_COMPILER="$PREFIX_WIN/bin/g++.exe" \
  -DCMAKE_PREFIX_PATH="$PREFIX_WIN" \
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
