#!/bin/bash
# Fetch the third-party sources the x86-64 build needs, into .tools/src/.
#
#   bash tools/fetch_sources.sh
#
# SDL3 itself is not fetched: it comes from the MSYS2 package
# (mingw-w64-ucrt-x86_64-sdl3), which already ships a static archive built for this
# toolchain. The sources here are the ones built locally:
#
#   SDL_image  – only PNG + JPG, through the decoders it carries (stb)
#   SDL_ttf    – vendored FreeType, without HarfBuzz or PlutoSVG
#   lua        – 5.4.7, as the scripting runtime
#   thtk       – only thdat is built, to unpack th07.dat
#
# The clones go over SSH when a key is available, since HTTPS to GitHub is unreliable on
# some networks; without a key they fall back to HTTPS. Nothing here is committed: .tools/
# is ignored.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$ROOT/.tools/src
KEY=${TH07_SSH_KEY:-${HOME:-/home/$USER}/.ssh/id_ed25519}

if [ -f "$KEY" ]; then
  export GIT_SSH_COMMAND="/usr/bin/ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=30 -i $KEY"
  echo "== using SSH key: $KEY"
else
  echo "== no SSH key at $KEY; cloning over HTTPS"
fi

mkdir -p "$SRC"

clone() {
  local name="$1" ssh_url="$2" tag="$3" https_url="$4"
  local dest="$SRC/$name"
  if [ -d "$dest/.git" ]; then
    echo "== $name already present"
    return 0
  fi
  echo "== cloning $name ($tag)"
  if ! git clone --depth 1 --branch "$tag" "$ssh_url" "$dest" 2>&1 | tail -2; then
    echo "   SSH clone failed, retrying over HTTPS"
    rm -rf "$dest"
    git clone --depth 1 --branch "$tag" "$https_url" "$dest" 2>&1 | tail -2
  fi
}

clone SDL_image \
  git@github.com:libsdl-org/SDL_image.git release-3.4.10 \
  https://github.com/libsdl-org/SDL_image.git
clone SDL_ttf \
  git@github.com:libsdl-org/SDL_ttf.git release-3.2.2 \
  https://github.com/libsdl-org/SDL_ttf.git
clone lua \
  git@github.com:lua/lua.git v5.4.7 \
  https://github.com/lua/lua.git
clone thtk \
  git@github.com:thpatch/thtk.git master \
  https://github.com/thpatch/thtk.git

# SDL_ttf keeps FreeType as a submodule. Only FreeType is fetched: the game renders
# unshaped text, so HarfBuzz and PlutoSVG stay off in the SDL_ttf configure.
TTF=$SRC/SDL_ttf
if [ ! -f "$TTF/external/freetype/CMakeLists.txt" ]; then
  echo "== fetching FreeType"
  rmdir "$TTF/external/freetype" 2>/dev/null || true
  FREETYPE_SSH=git@github.com:libsdl-org/freetype.git
  FREETYPE_HTTPS=https://github.com/libsdl-org/freetype.git
  if ! git clone --depth 1 --branch VER-2-13-2-SDL "$FREETYPE_SSH" "$TTF/external/freetype" 2>&1 | tail -2; then
    echo "   SSH clone failed, retrying over HTTPS"
    rm -rf "$TTF/external/freetype"
    git clone --depth 1 --branch VER-2-13-2-SDL "$FREETYPE_HTTPS" "$TTF/external/freetype" 2>&1 | tail -2
  fi
fi

echo
echo "=== sources in $SRC ==="
for d in SDL_image SDL_ttf lua thtk; do
  if [ -d "$SRC/$d" ]; then
    printf '%-10s %s\n' "$d" "$(git -C "$SRC/$d" describe --tags --always 2>/dev/null)"
  else
    printf '%-10s MISSING\n' "$d"
  fi
done
