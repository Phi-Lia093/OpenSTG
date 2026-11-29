"""Build the game's sources into a headless test program, with the test as the entry point.

The dependency set turned out to be the whole game: compiling the interpreter alone pulls in
`GameManager`, which pulls in `Chain`, which pulls in the interface, and so on until nothing is
missing. So the program is the game's own objects, every one of them, linked against a different
`main`.

That is not a compromise. `main.cpp` is what drives SDL and the frame loop; without it, nothing
initialises a window, and the interpreter runs on its own data structures. The question this
answers is whether that is actually true -- whether the game's code can be linked and run with no
display at all.

    python test/build_headless.py            # build
    python test/build_headless.py --run      # build and run once
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.tools/headless'
sys.path.insert(0, str(ROOT / 'test'))

import build_original_vm as b

# Everything except the game's entry point, which the test replaces.
SOURCES = sorted(
    path.relative_to(ROOT).as_posix()
    for path in (ROOT / 'src').rglob('*.cpp')
    if path.name != 'main.cpp'
)

LIBS = ['SDL3-static.lib', 'SDL3_image-static.lib', 'SDL3_ttf-static.lib', 'lua54-static.lib',
        'user32.lib', 'gdi32.lib', 'winmm.lib', 'ole32.lib', 'advapi32.lib',
        'shell32.lib', 'setupapi.lib', 'oleaut32.lib', 'uuid.lib', 'version.lib',
        'opengl32.lib', 'imm32.lib']


def main() -> int:
    env = b.find_environment()
    if env is None:
        print('no Windows SDK')
        return 1
    BUILD.mkdir(parents=True, exist_ok=True)

    print(f'compiling {len(SOURCES) + 1} sources')
    command = [str(b.CL), '/nologo', '/MT', '/std:c++17', '/EHsc', '/O2',
               '/D_CRT_SECURE_NO_WARNINGS', '/D_USE_MATH_DEFINES', '/DTH07_HEADLESS',
               '/wd4996', '/wd4244', '/wd4267', '/wd4245', '/wd4018', '/wd4838',
               *[str(ROOT / s) for s in SOURCES],
               str(ROOT / 'test/host/main.cpp'),
               '/c', '/Fo' + str(BUILD) + '\\']
    result = subprocess.run(command, env=env, capture_output=True, text=True)
    if result.returncode != 0:
        errors = [line for line in (result.stdout + result.stderr).splitlines()
                  if ' error ' in line]
        print('\n'.join(errors[:20]))
        print(f'{len(errors)} compile errors')
        return 1

    objects = sorted(str(path.resolve()) for path in BUILD.glob('*.obj'))
    link_command = [str(b.CL), '/nologo', '/MT', '/EHsc', *objects,
                    '/Fe:' + str((BUILD / 'headless.exe').resolve()), '/link', *LIBS]
    link = subprocess.run(link_command, env=env, capture_output=True, text=True,
                          cwd=str(BUILD.resolve()))
    if link.returncode != 0:
        text = link.stdout + link.stderr
        missing = re.findall(r'unresolved external symbol ".*?" \(([^)]+)\)', text)
        print(f'{len(set(missing))} unresolved symbols')
        for symbol in sorted(set(missing))[:20]:
            print(f'  {symbol[:70]}')
        errors = [line for line in text.splitlines() if 'error' in line and 'LNK2019' not in line]
        print('\n'.join(errors[:10]))
        return 1

    print(f'built {BUILD / "headless.exe"}')

    if '--run' in sys.argv:
        ecl = BUILD / 'ecldata1.ecl'
        if not ecl.exists():
            ecl.write_bytes((ROOT / 'build/run/th07.data/ecldata1.ecl').read_bytes())
        run = subprocess.run([str(BUILD / 'headless.exe'), str(ecl), '1'],
                             capture_output=True, text=True, timeout=60, cwd=BUILD)
        print('--- run ---')
        print(run.stdout[:3000])
        print(run.stderr[:1500])
        print('exit', run.returncode)
    return 0


if __name__ == '__main__':
    sys.exit(main())
