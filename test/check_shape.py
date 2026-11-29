"""Check a hand-written subroutine against the binary interpreter, instruction for instruction.

The new file shape is a transcription: one line per instruction, the same arguments, in the same
order, with Lua's own `goto` for jumps. Before the converter is changed to produce it, one
subroutine is written by hand and checked here -- if the shape cannot be transcribed faithfully, no
generator is going to do it either.

    python test/check_shape.py
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HEADLESS = ROOT / '.tools/headless'
DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'

LINE = re.compile(r's=-?\d+ depth=\d+ t=\d+ \w+\(')


def original(stage: int, sub: int, frames: int = 3000) -> list[str]:
    result = subprocess.run(
        [str(HEADLESS / 'headless.exe'), f'th07.data/ecldata{stage}.ecl', str(sub), '3', str(frames),
         '0'],
        capture_output=True, text=True, timeout=120, cwd=HEADLESS)
    return [line for line in result.stdout.splitlines() if LINE.match(line)]


def lua(stage_table: Path, sub: int, steps: int = 4000) -> list[str]:
    result = subprocess.run(
        [str(DRIVER), str(RUNNER), str(stage_table), str(sub), str(steps), '3', '0'],
        capture_output=True, text=True, timeout=120)
    if result.returncode != 0:
        print(result.stderr[:800])
        return []
    return [line for line in result.stdout.splitlines() if LINE.match(line)]


def main() -> int:
    # A table holding just the one subroutine, so the runner can load the hand-written file without
    # the generated one being involved.
    shape = ROOT / 'test/shape/sub3.lua'
    table = ROOT / 'test/shape/sub3_table.lua'
    table.write_text(
        'local sub = dofile("test/shape/sub3.lua")\nreturn { [3] = sub }\n', encoding='utf-8')

    wanted = original(1, 3)
    got = lua(table, 3)

    print(f'original {len(wanted)} instructions, written {len(got)}')
    for index in range(max(len(wanted), len(got))):
        was = wanted[index] if index < len(wanted) else '(none)'
        is_ = got[index] if index < len(got) else '(none)'
        mark = '  ' if was == is_ else '>>'
        if mark == '>>' or index < 4:
            print(f'{mark} {was[:60]:60} | {is_[:60]}')

    same = sum(1 for index in range(min(len(wanted), len(got)))
               if wanted[index] == got[index])
    print(f'\n{same} of the first {min(len(wanted), len(got))} agree')
    return 0 if same == min(len(wanted), len(got)) and wanted == got[:len(wanted)] else 1


if __name__ == '__main__':
    raise SystemExit(main())
