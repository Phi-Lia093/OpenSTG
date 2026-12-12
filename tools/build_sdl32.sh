#!/bin/bash
# Build SDL3, SDL3_image and SDL3_ttf as 32-bit static libraries into .tools/static/.
#
#   bash tools/build_sdl32.sh
#
# MSYS2's mingw32 repository carries no SDL3 at all, and upstream no longer ships a prebuilt
# 32-bit package, so the archives are built from the sources fetch_sources.sh cloned.
#
# The configuration is deliberately small:
#
#   * SDL_image keeps JPEG and PNG only -- the game loads the original JPEGs and the PNGs
#     the animations were converted to, and nothing else. Both go through the decoders
#     SDL_image carries (stb), so no libjpeg or libpng is pulled in.
#   * SDL_ttf is built with its vendored FreeType and without HarfBuzz or PlutoSVG: the
#     game renders a single line of unshaped text per string.
#
# Everything is static, so the resulting executable needs no DLLs beside it.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$ROOT/.tools/src
STAGE=$ROOT/.tools/static
BUILD=$ROOT/.tools/static-build

export PATH=/mingw32/bin:/usr/bin:$PATH

for tree in SDL SDL_image SDL_ttf; do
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

rm -rf "$STAGE" "$BUILD"
mkdir -p "$STAGE" "$BUILD"

COMMON=(
  -G Ninja
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_INSTALL_PREFIX="$STAGE"
  -DCMAKE_C_COMPILER=i686-w64-mingw32-gcc
  -DCMAKE_CXX_COMPILER=i686-w64-mingw32-g++
  -DBUILD_SHARED_LIBS=OFF
  -DCMAKE_POSITION_INDEPENDENT_CODE=OFF
)

step() { echo; echo "########## $* ##########"; }

step "configure SDL3"
cmake -S "$SRC/SDL" -B "$BUILD/sdl" "${COMMON[@]}" \
  -DSDL_STATIC=ON \
  -DSDL_SHARED=OFF \
  -DSDL_TESTS=OFF \
  -DSDL_TEST_LIBRARY=OFF \
  -DSDL_EXAMPLES=OFF \
  -DSDL_INSTALL_TESTS=OFF \
  -DSDL_INSTALL_DOCS=OFF \
  -DSDL_DIRECTX=OFF \
  -DSDL_WASAPI=ON \
  -DSDL_OPENGL=ON \
  -DSDL_OPENGLES=OFF \
  -DSDL_VULKAN=OFF
step "build SDL3"
cmake --build "$BUILD/sdl" --parallel
cmake --install "$BUILD/sdl"

step "configure SDL3_image"
cmake -S "$SRC/SDL_image" -B "$BUILD/image" "${COMMON[@]}" \
  -DSDL3_DIR="$STAGE/lib/cmake/SDL3" \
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
  -DSDLIMAGE_JPG_LIBJPEG=OFF \
  -DSQLITE3_FOUND=FALSE
step "build SDL3_image"
cmake --build "$BUILD/image" --parallel
cmake --install "$BUILD/image"

step "configure SDL3_ttf"
cmake -S "$SRC/SDL_ttf" -B "$BUILD/ttf" "${COMMON[@]}" \
  -DSDL3_DIR="$STAGE/lib/cmake/SDL3" \
  -DSDLTTF_VENDORED=ON \
  -DSDLTTF_HARFBUZZ=OFF \
  -DSDLTTF_PLUTOSVG=OFF \
  -DSDLTTF_SAMPLES=OFF \
  -DSDLTTF_TESTS=OFF
step "build SDL3_ttf"
cmake --build "$BUILD/ttf" --parallel
cmake --install "$BUILD/ttf"

step "staged libraries"
find "$STAGE" -name '*.a' -exec ls -lh {} \;
