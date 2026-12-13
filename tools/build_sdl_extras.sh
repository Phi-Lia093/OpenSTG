#!/bin/bash
# Build SDL3_image and SDL3_ttf as 64-bit static libraries into .tools/static/.
#
#   bash tools/build_sdl_extras.sh
#
# SDL3 itself is not rebuilt: it comes from the MSYS2 package and its static archive is
# already in /ucrt64/lib. These two are built from source because their packaged CMake
# interfaces pull in every image format and HarfBuzz, which would either drag DLLs into the
# executable or fail to find all the format packages.
#
# The configuration is deliberately small:
#
#   * SDL_image keeps JPEG and PNG only. Both decode through the stb code SDL_image carries,
#     so no libjpeg/libpng is pulled in.
#   * SDL_ttf uses its vendored FreeType, without HarfBuzz or PlutoSVG: the game renders a
#     single line of unshaped text per string.
#
# Everything installs to .tools/static, next to the Lua archive built by build_lua.sh.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$ROOT/.tools/src
STAGE=$ROOT/.tools/static
BUILD=$ROOT/.tools/static-build

case "${MSYSTEM:-}" in
  UCRT64)  PREFIX=/ucrt64 ;;
  MINGW64) PREFIX=/mingw64 ;;
  *)       PREFIX=/ucrt64 ;;
esac
export PATH=$PREFIX/bin:/usr/bin:$PATH

SDL3_DIR=${SDL3_DIR:-$PREFIX/lib/cmake/SDL3}
CC=${CC:-gcc}
CXX=${CXX:-g++}

for tree in SDL_image SDL_ttf; do
  if [ ! -d "$SRC/$tree" ]; then
    echo "missing source: $SRC/$tree"
    echo "Run: bash tools/fetch_sources.sh"
    exit 1
  fi
done
if [ ! -f "$SRC/SDL_ttf/external/freetype/CMakeLists.txt" ]; then
  echo "missing FreeType under SDL_ttf/external/"
  echo "Run: bash tools/fetch_sources.sh"
  exit 1
fi
if [ ! -f "$SDL3_DIR/SDL3Config.cmake" ]; then
  echo "SDL3 package not found at $SDL3_DIR"
  echo "Install it with: pacman -S --needed mingw-w64-ucrt-x86_64-sdl3"
  exit 1
fi

mkdir -p "$STAGE/lib" "$STAGE/include"
rm -rf "$BUILD"
mkdir -p "$BUILD"

COMMON=(
  -G Ninja
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_INSTALL_PREFIX="$STAGE"
  -DCMAKE_C_COMPILER="$CC"
  -DCMAKE_CXX_COMPILER="$CXX"
  -DBUILD_SHARED_LIBS=OFF
  -DCMAKE_POSITION_INDEPENDENT_CODE=OFF
)

step() { echo; echo "########## $* ##########"; }

step "configure SDL3_image"
cmake -S "$SRC/SDL_image" -B "$BUILD/image" "${COMMON[@]}" \
  -DSDL3_DIR="$SDL3_DIR" \
  -DSDLIMAGE_SAMPLES=OFF \
  -DSDLIMAGE_TESTS=OFF \
  -DSDLIMAGE_INSTALL=ON \
  -DSDLIMAGE_BACKEND_STB=ON \
  -DSDLIMAGE_BACKEND_IMAGEIO=OFF \
  -DSDLIMAGE_AVIF=OFF \
  -DSDLIMAGE_BMP=OFF \
  -DSDLIMAGE_GIF=OFF \
  -DSDLIMAGE_JXL=OFF \
  -DSDLIMAGE_LBM=OFF \
  -DSDLIMAGE_PCX=OFF \
  -DSDLIMAGE_PNG=ON \
  -DSDLIMAGE_PNG_LIBPNG=OFF \
  -DSDLIMAGE_PNM=OFF \
  -DSDLIMAGE_QOI=OFF \
  -DSDLIMAGE_SVG=OFF \
  -DSDLIMAGE_TGA=OFF \
  -DSDLIMAGE_TIF=OFF \
  -DSDLIMAGE_WEBP=OFF \
  -DSDLIMAGE_XCF=OFF \
  -DSDLIMAGE_XPM=OFF \
  -DSDLIMAGE_XV=OFF \
  -DSDLIMAGE_ANI=OFF \
  -DSDLIMAGE_JPG=ON \
  -DSDLIMAGE_JPG_LIBJPEG=OFF
step "build SDL3_image"
cmake --build "$BUILD/image" --parallel
cmake --install "$BUILD/image"

step "configure SDL3_ttf"
cmake -S "$SRC/SDL_ttf" -B "$BUILD/ttf" "${COMMON[@]}" \
  -DSDL3_DIR="$SDL3_DIR" \
  -DSDLTTF_VENDORED=ON \
  -DSDLTTF_HARFBUZZ=OFF \
  -DSDLTTF_PLUTOSVG=OFF \
  -DSDLTTF_SAMPLES=OFF \
  -DSDLTTF_TESTS=OFF
step "build SDL3_ttf"
cmake --build "$BUILD/ttf" --parallel
cmake --install "$BUILD/ttf"

# The vendored FreeType is installed by SDL_ttf's install rules only in some versions.
# If it is not beside the archives, take the one the build produced and stage it here.
if [ ! -f "$STAGE/lib/libfreetype.a" ]; then
  found=$(find "$BUILD/ttf" -name 'libfreetype.a' -print -quit 2>/dev/null || true)
  if [ -n "$found" ]; then
    echo "== staging vendored FreeType: $found"
    cp "$found" "$STAGE/lib/libfreetype.a"
  else
    echo "warning: libfreetype.a was not produced; the game build needs it"
  fi
fi

step "staged libraries"
find "$STAGE" -name '*.a' -exec ls -lh {} \;
