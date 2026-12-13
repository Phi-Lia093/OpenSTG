#!/bin/bash
# Assemble build/run/ from a built executable and the converted assets.
#
#   bash tools/assemble_run.sh [path/to/th07.exe]
#
# All original formats have been converted into assets/; the run directory no longer needs
# th07.data/ or any original archive file. The original archive under .tools/ is only used by
# the one-time converters.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
RUN=$ROOT/build/run
ASSETS=$ROOT/assets

EXE=${1:-$ROOT/build/x64/th07.exe}

if [ ! -f "$EXE" ]; then
  echo "missing executable: $EXE"
  exit 1
fi
if [ ! -d "$ASSETS" ]; then
  echo "missing assets directory: $ASSETS"
  exit 1
fi

mkdir -p "$RUN"
rm -rf "$RUN/th07.data"

echo "== executable"
cp -f "$EXE" "$RUN/th07.exe"

echo "== assets beside the executable"
rm -rf "$RUN/assets"
cp -r "$ASSETS" "$RUN/assets"
# Markdown documents the repository, not the game.
find "$RUN/assets" -name '*.md' -delete

for required_asset in sht/ply00a.toml lang/jp_JP/ui.txt \
                      lang/jp_JP/musiccmt.txt lang/jp_JP/msg/msg1.json \
                      lang/jp_JP/end/end00.json lang/jp_JP/spellcards.txt \
                      ecl/ecldata1.lua std/stage1.json \
                      anm/ascii/animation.json \
                      demo/demorpy0.rpy image/th07logo.png; do
  if [ ! -f "$RUN/assets/$required_asset" ]; then
    echo "missing required asset: $required_asset"
    exit 1
  fi
done

echo "== music"
if [ -f "$ROOT/.tools/thbgm.dat" ]; then
  cp -f "$ROOT/.tools/thbgm.dat" "$RUN/thbgm.dat"
fi

echo
echo "== result"
echo "files in assets/:   $(find "$RUN/assets" -type f 2>/dev/null | wc -l)"
ls -lh "$RUN/th07.exe" "$RUN/thbgm.dat" 2>/dev/null | awk '{print $5, $9}'
