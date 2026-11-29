"""Link the original ECL interpreter into a test program and see whether it runs without the game.

This is the feasibility question for the whole approach: can the interpreter be compiled from the
game's own source, linked without SDL being initialised, and run with no window and no renderer? If
it can, two implementations can be compared directly and the comparison stops depending on
recordings.

Nothing under src/ is edited. The program is a few dozen lines; the interpreter is the game's.

    python test/build_original_vm.py            # build
    python test/build_original_vm.py --run      # build and run once
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.tools/orig-vm'
STAGE = ROOT / '.tools/static'

CL = Path(r'D:\toolchain\VS\VC\Tools\MSVC\14.44.35207\bin\Hostx86\x86\cl.exe')

# The game's own sources the interpreter needs. Everything else it references is either header-only
# or a symbol the program must provide itself.
SOURCES = [
    'src/script/EclManager.cpp',
    'src/script/EclDebug.cpp',
    'src/script/AnmManager.cpp',
    'src/script/AnmVm.cpp',
    'src/game/EnemyManager.cpp',
    'src/game/GameManager.cpp',
    'src/game/BulletManager.cpp',
    'src/game/Player.cpp',
    'src/game/Stage.cpp',
    'src/game/ItemManager.cpp',
    'src/game/EffectManager.cpp',
    'src/core/Supervisor.cpp',
    'src/core/Rng.cpp',
    'src/ui/Gui.cpp',
    'src/ui/AsciiManager.cpp',
    'src/audio/SoundPlayer.cpp',
]


def find_environment():
    msvc = CL.parents[3]
    sdk_root = Path(r'C:\Program Files (x86)\Windows Kits\10')
    sdk = None
    for include_dir in sorted((sdk_root / 'Include').iterdir(), reverse=True):
        version = include_dir.name
        if (sdk_root / 'Lib' / version / 'um/x86/kernel32.lib').is_file():
            sdk = version
            break
    if sdk is None:
        return None

    env = os.environ.copy()
    env['INCLUDE'] = ';'.join([
        str(msvc / 'include'),
        str(sdk_root / 'Include' / sdk / 'ucrt'),
        str(sdk_root / 'Include' / sdk / 'shared'),
        str(sdk_root / 'Include' / sdk / 'um'),
        str(STAGE / 'include'),
        str(ROOT / 'src'),
    ])
    env['LIB'] = ';'.join([
        str(msvc / 'lib/x86'),
        str(sdk_root / 'Lib' / sdk / 'ucrt/x86'),
        str(sdk_root / 'Lib' / sdk / 'um/x86'),
        str(STAGE / 'lib'),
    ])
    return env


def main() -> int:
    env = find_environment()
    if env is None:
        print('no usable Windows SDK')
        return 1

    BUILD.mkdir(parents=True, exist_ok=True)

    sources = [str(ROOT / name) for name in SOURCES] + [str(ROOT / 'test/host/main.cpp')]
    command = [
        str(CL), '/nologo', '/MT', '/std:c++17', '/EHsc', '/O2',
        '/D_CRT_SECURE_NO_WARNINGS', '/D_USE_MATH_DEFINES',
        '/wd4996', '/wd4244', '/wd4267', '/wd4245', '/wd4018',
        *sources,
        '/Fe:' + str(BUILD / 'origvm.exe'),
        '/Fo' + str(BUILD) + '\\',
        '/link', 'SDL3-static.lib', 'lua54-static.lib',
        'user32.lib', 'gdi32.lib', 'winmm.lib', 'ole32.lib', 'advapi32.lib',
        'shell32.lib', 'setupapi.lib', 'oleaut32.lib', 'uuid.lib', 'version.lib',
        'opengl32.lib',
    ]
    result = subprocess.run(command, env=env, capture_output=True, text=True)

    errors = [line for line in (result.stdout + result.stderr).splitlines()
              if ' error ' in line or line.startswith('LNK')]
    if result.returncode != 0 or errors:
        print('\n'.join(errors[:40]))
        print(f'\n{len(errors)} diagnostics; the build did not finish')
        return 1

    print(f'built {BUILD / "origvm.exe"}')

    if '--run' in sys.argv:
        if not (BUILD / 'ecldata1.ecl').exists():
            (BUILD / 'ecldata1.ecl').write_bytes(
                (ROOT / 'build/run/th07.data/ecldata1.ecl').read_bytes())
        run = subprocess.run([str(BUILD / 'origvm.exe'), str(BUILD / 'ecldata1.ecl'), '1'],
                             capture_output=True, text=True, timeout=60, cwd=BUILD)
        print('--- run ---')
        print(run.stdout[:2000])
        print(run.stderr[:1000])
        print('exit', run.returncode)
    return 0


if __name__ == '__main__':
    sys.exit(main())
