#!/bin/bash
# Fetch the sources the 32-bit MinGW build needs, over SSH.
#
#   bash tools/fetch_sources.sh
#
# HTTPS to GitHub is unreliable on some networks; SSH with the user's key is not. Every
# clone here goes through git@github.com, so GIT_SSH_COMMAND is set from TH07_SSH_KEY (the
# path to a private key) and defaults to the usual Windows location.
#
# The sources land in .tools/src/ and are never committed: they are third-party trees, and
# .tools/ is ignored.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$ROOT/.tools/src
KEY=${TH07_SSH_KEY:-/c/Users/$USERNAME/.ssh/id_ed25519}

export GIT_SSH_COMMAND="/usr/bin/ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=30 -i $KEY"

mkdir -p "$SRC"

clone() {
  local name="$1" url="$2" tag="$3"
  local dest="$SRC/$name"
  if [ -d "$dest/.git" ]; then
    echo "== $name already present"
    return 0
  fi
  echo "== cloning $name ($tag)"
  git clone --depth 1 --branch "$tag" "$url" "$dest" 2>&1 | tail -2
}

# SDL_image 3.4 requires SDL3 >= 3.4, so the three SDL trees come from the same generation.
# SDL_ttf has no 3.4 release; its 3.2 tag builds against the 3.4 headers and only needs the
# 3.2 public API the game uses.
clone SDL       git@github.com:libsdl-org/SDL.git       release-3.4.22
clone SDL_image git@github.com:libsdl-org/SDL_image.git release-3.4.10
clone SDL_ttf   git@github.com:libsdl-org/SDL_ttf.git   release-3.2.2
clone lua       git@github.com:lua/lua.git              v5.4.7
clone thtk      git@github.com:thpatch/thtk.git         master

# SDL_ttf keeps FreeType as a submodule. Only FreeType is fetched: the game renders
# unshaped text, so HarfBuzz and PlutoSVG stay off in the SDL_ttf configure.
TTF=$SRC/SDL_ttf
if [ ! -f "$TTF/external/freetype/CMakeLists.txt" ]; then
  echo "== fetching FreeType"
  rmdir "$TTF/external/freetype" 2>/dev/null || true
  git clone --depth 1 --branch VER-2-13-2-SDL \
    git@github.com:libsdl-org/freetype.git "$TTF/external/freetype" 2>&1 | tail -2
fi

echo
echo "=== sources in $SRC ==="
for d in SDL SDL_image SDL_ttf lua thtk; do
  if [ -d "$SRC/$d" ]; then
    printf '%-10s %s\n' "$d" "$(git -C "$SRC/$d" describe --tags --always 2>/dev/null)"
  else
    printf '%-10s MISSING\n' "$d"
  fi
done
