#!/bin/bash
# Build Lua 5.4 as a 32-bit static library into .tools/static/.
#
#   bash tools/build_lua32.sh
#
# Lua ships a Makefile rather than a CMake project, so the sources are compiled directly.
# lua.c and luac.c are the standalone interpreter and compiler, and onelua.c is the
# single-file amalgamation that #includes every other source; none of the three belongs in
# the archive the game links.
#
# luaconf.h selects LUA_USE_WINDOWS on _WIN32 by itself, so the Windows build of Lua is what
# comes out: no dlopen, no POSIX paths.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$ROOT/.tools/src/lua
STAGE=$ROOT/.tools/static
BUILD=$ROOT/.tools/lua-build

export PATH=/mingw32/bin:/usr/bin:$PATH

if [ ! -f "$SRC/lua.h" ]; then
  echo "missing Lua source: $SRC"
  echo "Run: bash tools/fetch_sources.sh"
  exit 1
fi

rm -rf "$BUILD"
mkdir -p "$BUILD" "$STAGE/include/lua" "$STAGE/lib"

CC=i686-w64-mingw32-gcc
CFLAGS="-O2 -Wall -Wno-unused-but-set-variable"

echo "== compiling"
objects=()
for f in "$SRC"/*.c; do
  base=$(basename "$f" .c)
  case "$base" in
    lua|luac|onelua) continue ;;
  esac
  "$CC" $CFLAGS -c "$f" -I"$SRC" -o "$BUILD/$base.o"
  objects+=("$BUILD/$base.o")
done
echo "   ${#objects[@]} objects"

echo "== archiving"
rm -f "$STAGE/lib/liblua54.a"
ar rcs "$STAGE/lib/liblua54.a" "${objects[@]}"

echo "== headers"
cp "$SRC"/*.h "$STAGE/include/lua/"
[ -f "$SRC/lua.hpp" ] && cp "$SRC/lua.hpp" "$STAGE/include/lua/"

ls -lh "$STAGE/lib/liblua54.a"
