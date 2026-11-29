"""Compile the interpreter plus whatever the linker asks for, one round at a time.

Each round links, reads what is missing, and adds the source file that defines it if the name maps
to one. What this finds is the true dependency set, rather than a guess from the include graph --
which said thirty-six headers and would have been wrong in both directions.

The mapping from a missing member to the file that defines it is read from src/ rather than
hard-coded: a name appears in exactly one .cpp usually, and that is the file.

    python test/host_grow.py [rounds]
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.tools/orig-vm'
sys.path.insert(0, str(ROOT / 'test'))

import build_original_vm as b

SOURCES = [
    'src/script/EclManager.cpp',
    'src/script/EclDebug.cpp',
    'src/core/Rng.cpp',
]

LIBS = ['SDL3-static.lib', 'lua54-static.lib', 'user32.lib', 'gdi32.lib', 'winmm.lib',
        'ole32.lib', 'advapi32.lib', 'shell32.lib', 'setupapi.lib', 'oleaut32.lib',
        'uuid.lib', 'version.lib', 'opengl32.lib']


def compile_all(env) -> bool:
    command = [str(b.CL), '/nologo', '/MT', '/std:c++17', '/EHsc', '/O2',
               '/D_CRT_SECURE_NO_WARNINGS', '/D_USE_MATH_DEFINES',
               '/wd4996', '/wd4244', '/wd4267', '/wd4245', '/wd4018']
    command += [str(ROOT / s) for s in SOURCES]
    command += [str(ROOT / 'test/host/main.cpp')]
    command += ['/c', '/Fo' + str(BUILD) + '\\']
    result = subprocess.run(command, env=env, capture_output=True, text=True)
    if result.returncode != 0:
        errors = [line for line in (result.stdout + result.stderr).splitlines()
                  if ' error ' in line]
        print('\n'.join(errors[:15]))
        return False
    return True


def link(env) -> tuple[bool, list[str]]:
    objects = [str(BUILD / f'{Path(s).stem}.obj') for s in SOURCES]
    objects.append(str(BUILD / 'main.obj'))
    command = [str(b.CL), '/nologo', '/MT', '/EHsc', *objects,
               '/Fe:' + str(BUILD / 'origvm.exe'), '/link', *LIBS]
    result = subprocess.run(command, env=env, capture_output=True, text=True, cwd=BUILD)
    text = result.stdout + result.stderr
    missing = re.findall(r'unresolved external symbol ".*?" \(([^)]+)\)', text)
    return result.returncode == 0, missing


def find_definer(name: str) -> str | None:
    """The .cpp that defines a missing member, by searching for its bare name."""
    hits = []
    for path in (ROOT / 'src').rglob('*.cpp'):
        text = path.read_text(encoding='utf-8', errors='replace')
        if re.search(rf'\b{re.escape(name)}\s*\(', text):
            hits.append(path.relative_to(ROOT).as_posix())
    return hits[0] if len(hits) == 1 else None


def main() -> int:
    rounds = int(sys.argv[1]) if len(sys.argv) > 1 else 12
    env = b.find_environment()
    if env is None:
        print('no Windows SDK')
        return 1
    BUILD.mkdir(parents=True, exist_ok=True)

    for round_ in range(rounds):
        if not compile_all(env):
            print(f'round {round_}: did not compile')
            return 1
        ok, missing = link(env)
        if ok:
            print(f'round {round_}: linked ({len(SOURCES)} sources)')
            print('  ' + '\n  '.join(SOURCES))
            return 0

        added = 0
        for symbol in missing:
            name = symbol.split('@')[0].lstrip('?')
            if not name or not name[0].isalpha():
                continue
            definer = find_definer(name)
            if definer and definer not in SOURCES:
                SOURCES.append(definer)
                added += 1
        print(f'round {round_}: {len(missing)} missing, added {added} sources -> {len(SOURCES)}')
        if added == 0:
            print('  nothing further can be resolved by this rule; still missing:')
            for symbol in sorted(set(missing))[:20]:
                print(f'    {symbol[:70]}')
            return 1
    return 1


if __name__ == '__main__':
    sys.exit(main())
