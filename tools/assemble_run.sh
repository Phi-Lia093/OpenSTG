#!/bin/bash
# Assemble build/run/ from a built executable and the game's data.
#
#   bash tools/assemble_run.sh [path/to/th07.exe]
#
# build/run/ holds everything the executable needs at runtime:
#
#   th07.exe        the program
#   th07.data/      the original data that is still read, and nothing else
#   assets/         the converted content, which AssetStore reads first
#   thbgm.dat       the music stream, copied unchanged
#
# The original formats the project has replaced are not copied into th07.data/ any more:
#
#   *.anm          animations are assets/anm/<name>/animation.json + textures
#   ecldataN.ecl   subroutines and timelines are assets/ecl/ecldataN.lua
#   *.sht          player shot data is assets/sht/<name>.toml
#   thbgm.fmt      the track table is assets/audio/bgm.toml
#   se_*.wav       the effects are packed into assets/audio/se.pcm + se.toml
#   *.mid          the music is carried as assets/audio/midi/*.mid
#   musiccmt.txt   carried in assets/ as the Shift-JIS original until i18n
#   *.ver          no longer read; the version check was removed
#   demorpy*.rpy   attract-mode replays are assets/demo/demorpyN.rpy (text form)
#
# What remains is what the game still opens: the version file, the stage/message/ending
# scripts, the shot data, the JPEGs, the music comments and the attract-mode replays.
#
# The archive is read from .tools/th07.archive/, which tools/build.sh unpacks from
# .tools/th07.dat. An existing th07.data/ is rebuilt from it every time, so a stale copy of
# a file from an earlier extraction cannot survive.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
RUN=$ROOT/build/run
ARCHIVE=$ROOT/.tools/th07.archive
DATA=$RUN/th07.data

EXE=${1:-$ROOT/build/x64/th07.exe}

if [ ! -f "$EXE" ]; then
  echo "missing executable: $EXE"
  exit 1
fi
if [ ! -d "$ARCHIVE" ]; then
  echo "missing extracted archive: $ARCHIVE"
  echo "Run: bash tools/build.sh"
  exit 1
fi

mkdir -p "$RUN"

echo "== executable"
cp -f "$EXE" "$RUN/th07.exe"

echo "== data directory"
rm -rf "$DATA"
mkdir -p "$DATA"
cp -r "$ARCHIVE"/. "$DATA"/

echo "== pruning formats the assets replaced"
(
  cd "$DATA"
  rm -f -- *.anm ecldata*.ecl *.sht thbgm.fmt se_*.wav *.mid musiccmt.txt *.ver demorpy*.rpy
  rm -f -- *.jpg
)

echo "== checking what the game still needs"
for required in msg1.dat stage1.std end00.end; do
  if [ ! -f "$DATA/$required" ]; then
    echo "missing required data file: $required"
    exit 1
  fi
done

echo "== assets beside the executable"
rm -rf "$RUN/assets"
if [ -d "$ROOT/assets" ]; then
  cp -r "$ROOT/assets" "$RUN/assets"
  # Markdown documents the repository, not the game.
  find "$RUN/assets" -name '*.md' -delete
fi
for required_asset in sht/ply00a.toml musiccmt.txt ecl/ecldata1.lua \
                      anm/ascii/animation.json demo/demorpy0.rpy image/th07logo.png; do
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
echo "files in th07.data: $(find "$DATA" -type f | wc -l)"
echo "size of th07.data:  $(du -sh "$DATA" | cut -f1)"
echo "files in assets/:   $(find "$RUN/assets" -type f 2>/dev/null | wc -l)"
ls -lh "$RUN/th07.exe" "$RUN/thbgm.dat" 2>/dev/null | awk '{print $5, $9}'
