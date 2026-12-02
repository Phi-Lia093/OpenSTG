#!/usr/bin/env python3
"""

Build the game on Windows with SDL linked statically, and assemble build/run/.

    python tools/build_portable.py            # configure + build + assemble
    python tools/build_portable.py --clean    # wipe build/ first

The executable links SDL3, SDL3_image and SDL3_ttf as static libraries, so build/run/
holds no SDL DLLs; everything it needs at runtime is a Windows system DLL. The archives
come from tools/build_sdl_static.py, which has to run once beforehand.

Game data is the th07.data/ asset directory, produced from the original archive by
tools/extract_assets.py, plus thbgm.dat and a font.
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / ".tools"
BUILD = ROOT / "build"

STATIC = TOOLS / "static"

# Files copied next to the executable. The font is embedded in the resource section, so the
# only game data that has to sit beside the executable is the music stream; the rest is the
# th07.data/ directory produced by extract_assets.py.
ASSETS = [
    (TOOLS / "thbgm.dat", "thbgm.dat"),
]


def find_cmake() -> Path | None:
    """cmake from PATH, or the copy that ships with Visual Studio."""
    found = shutil.which("cmake")
    if found:
        return Path(found)
    for candidate in (
        Path(r"D:\toolchain\VS\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"),
        Path(r"C:\Program Files\CMake\bin\cmake.exe"),
    ):
        if candidate.is_file():
            return candidate
    return None


def find_vs_generator(cmake: Path) -> str:
    """Newest Visual Studio generator this cmake knows about."""
    result = subprocess.run([str(cmake), "--help"], capture_output=True, text=True,
                            errors="replace")
    for version in ("17 2022", "16 2019", "15 2017"):
        if f"Visual Studio {version}" in result.stdout:
            return f"Visual Studio {version}"
    raise SystemExit("no supported Visual Studio generator found")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--clean", action="store_true")
    args = parser.parse_args()

    cmake = find_cmake()
    if cmake is None:
        print("cmake not found")
        return 1

    for lib, what in ((STATIC / "lib/SDL3-static.lib", "SDL3"),
                      (STATIC / "lib/SDL3_image-static.lib", "SDL3_image"),
                      (STATIC / "lib/SDL3_ttf-static.lib", "SDL3_ttf")):
        if not lib.is_file():
            print(f"missing static {what}: {lib}")
            print("Run: python tools/build_sdl_static.py")
            return 1

    if args.clean:
        shutil.rmtree(BUILD, ignore_errors=True)
    BUILD.mkdir(parents=True, exist_ok=True)

    # The soundfont goes into the executable as data in a section, through an object file this writes.
    # It is only regenerated when the source is newer, because it is twenty megabytes.
    soundfont = ROOT / "assets/audio/MicrosoftGSWavetableSynth.sf2"
    embedded = BUILD / "soundfont.obj"
    if soundfont.exists() and (not embedded.exists() or
                               embedded.stat().st_mtime < soundfont.stat().st_mtime):
        embed = [sys.executable, str(ROOT / "tools" / "embed_binary.py"), str(soundfont),
                 str(embedded), "soundfont_data"]
        result = subprocess.run(embed, capture_output=True, text=True, errors="replace")
        print(result.stdout.strip())
        if result.returncode != 0:
            print(result.stderr[-2000:])
            return 1

    generator = find_vs_generator(cmake)
    configure = [str(cmake), "-S", str(ROOT), "-B", str(BUILD),
                 "-G", generator, "-A", "Win32"]
    print(" ".join(configure))
    result = subprocess.run(configure, capture_output=True, text=True, errors="replace")
    print(result.stdout[-4000:])
    if result.returncode != 0:
        print(result.stderr[-4000:])
        return 1

    result = subprocess.run([str(cmake), "--build", str(BUILD), "--config", "Release"],
                            capture_output=True, text=True, errors="replace")
    print(result.stdout[-6000:])
    if result.returncode != 0:
        print(result.stderr[-4000:])
        return 1

    exe = next(BUILD.rglob("th07.exe"), None)
    if exe is None:
        print("no th07.exe produced")
        return 1

    run_dir = BUILD / "run"
    run_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(exe, run_dir / "th07.exe")
    for source, name in ASSETS:
        if source.exists():
            shutil.copy2(source, run_dir / name)
        else:
            print(f"warning: missing {source}")

    # The game data: unpack the original archive into th07.data/ unless it is already there.
    if not (run_dir / "th07.data").is_dir():
        extract = subprocess.run(
            [sys.executable, str(ROOT / "tools/extract_assets.py"),
             "--out", str(run_dir / "th07.data")],
            capture_output=True, text=True, errors="replace")
        print(extract.stdout[-2000:])
        if extract.returncode != 0:
            print("asset extraction failed; the game will not start without th07.data/")
            return 1

    # The converted assets, copied whole beside the data. They are read from here in preference
    # to th07.data/, so they are source rather than something built from the archive: the
    # animations in Lua, the textures taken out of them, and whatever else has been converted.
    # The archive still holds an anm/ of its own, and the store looking here first is what makes
    # it ignored.
    asset_source = ROOT / "assets"
    asset_target = run_dir / "assets"
    if asset_source.is_dir():
        if asset_target.exists():
            shutil.rmtree(asset_target)
        shutil.copytree(asset_source, asset_target)
        copied = sum(1 for item in asset_target.rglob("*") if item.is_file())
        print(f"assets/: {copied} files")

    print(f"\n{run_dir / 'th07.exe'}  ({(run_dir / 'th07.exe').stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
