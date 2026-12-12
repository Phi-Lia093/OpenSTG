#!/bin/bash
# Assemble build/run/ from a built executable and the game's data.
#
#   bash tools/assemble_run.sh [path/to/th07.exe]
#
# build/run/ holds everything the executable needs at runtime:
#
#   th07.exe        the program
#   th07.data/      the game's data, assets/ copied over the extracted archive
#   assets/         the converted content, read in preference to th07.data/
#   thbgm.dat       the music stream, copied unchanged
#
# assets/ wins over the archive for every file it provides, which is what lets a converted
# file replace an extracted one without a build change.
#
# The archive is read from .tools/th07.archive/, which tools/build_mingw32.sh unpacks from
# .tools/th07.dat. An existing th07.data/ is rebuilt from it every time, so a stale copy of
# a file from an earlier extraction cannot survive.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
RUN=$ROOT/build/run
ARCHIVE=$ROOT/.tools/th07.archive
DATA=$RUN/th07.data

EXE=${1:-$ROOT/build/mingw32/th07.exe}

if [ ! -f "$EXE" ]; then
  echo "missing executable: $EXE"
  exit 1
fi
if [ ! -d "$ARCHIVE" ]; then
  echo "missing extracted archive: $ARCHIVE"
  echo "Run: bash tools/build_mingw32.sh"
  exit 1
fi

mkdir -p "$RUN"

echo "== executable"
cp -f "$EXE" "$RUN/th07.exe"

echo "== data directory"
rm -rf "$DATA"
mkdir -p "$DATA"
cp -r "$ARCHIVE"/. "$DATA"/

echo "== assets over the archive"
if [ -d "$ROOT/assets" ]; then
  # Markdown documents the repository, not the game.
  ( cd "$ROOT/assets" && find . -type f ! -name '*.md' -print0 ) |
    while IFS= read -r -d '' rel; do
      mkdir -p "$DATA/$(dirname "$rel")"
      cp -f "$ROOT/assets/$rel" "$DATA/$rel"
    done
fi

echo "== assets beside the executable"
rm -rf "$RUN/assets"
if [ -d "$ROOT/assets" ]; then
  cp -r "$ROOT/assets" "$RUN/assets"
fi

echo "== music"
if [ -f "$ROOT/.tools/thbgm.dat" ]; then
  cp -f "$ROOT/.tools/thbgm.dat" "$RUN/thbgm.dat"
fi

echo
echo "== result"
echo "files in th07.data: $(find "$DATA" -type f | wc -l)"
echo "size of th07.data:  $(du -sh "$DATA" | cut -f1)"
ls -lh "$RUN/th07.exe" "$RUN/thbgm.dat" 2>/dev/null | awk '{print $5, $9}'
