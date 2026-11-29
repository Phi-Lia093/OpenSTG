"""Which instructions the headless interpreter can survive, found by running it.

The interpreter is the game's own, and some of its instructions reach into managers whose insides
are not there -- an effect manager with no renderer, an animation manager with no textures. Running
until it falls over, and then asking which instruction it fell on, is the only reliable way to find
out which those are: the source says what an instruction means, not what it touches on the way.

Each instruction is tried by starting a fresh run and letting it go until it stops, then recording
the last instruction reported. That instruction is the one that could not be finished.

    python test/probe_instructions.py
"""

from __future__ import annotations

import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HEADLESS = ROOT / '.tools/headless'

LINE = re.compile(r's=(\d+) depth=(\d+) t=(\d+) (\w+)\(')


def run(sub: int, frames: int = 40) -> tuple[list[str], bool]:
    result = subprocess.run([str(HEADLESS / 'headless.exe'), 'th07.data/ecldata1.ecl', str(sub), '3',
                             str(frames)],
                            capture_output=True, text=True, timeout=120, cwd=HEADLESS)
    lines = [m.group(4) for m in LINE.finditer(result.stdout)]
    stopped = 'stopped where an instruction needed the game' in result.stderr
    return lines, stopped


def main() -> int:
    subs = sys.argv[1:] or [str(n) for n in range(58)]

    survived = []
    stopped_at = {}

    for sub in subs:
        lines, stopped = run(int(sub))
        if stopped:
            last = lines[-1] if lines else '(none)'
            stopped_at.setdefault(last, 0)
            stopped_at[last] += 1
        else:
            survived.append(int(sub))

    print(f'{len(survived)} subroutines ran to their end: {survived}')
    print(f'\nthe instruction each stopping run stopped on:')
    for name, count in sorted(stopped_at.items(), key=lambda kv: -kv[1]):
        print(f'  {name:44} {count}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
