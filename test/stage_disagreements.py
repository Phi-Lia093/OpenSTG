"""Which subroutines of a stage the two interpreters disagree about, quickly.

The headless comparison runs both interpreters over one subroutine at a time, so a stage takes a few
seconds. What it cannot say is which of those disagreements would show in play: a difference after
`SPAWN_ENEMY_ABS` is the game running the spawned script and the Lua side not having an enemy
manager to do it with, which in the game is the same either way. A difference before any such
instruction is the one worth looking at.

`--early` reports only the disagreements that happen before the first instruction the game performs
on its own -- the ones that could change what a player sees.

    python test/stage_disagreements.py 6
"""

from __future__ import annotations

import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HEADLESS = ROOT / '.tools/headless'
DRIVER = ROOT / '.tools/ecl-vm-test/driver.exe'
RUNNER = ROOT / 'test/vm/ecl_runner.lua'

LINE = re.compile(r's=-?\d+ depth=\d+ t=\d+ (\w+)\(')

# Instructions whose effect is the game starting something else: another enemy's script, an
# interpolator the engine runs at the end of the frame. Past one of these the two interpretations
# part company for reasons that are not about the scripts.
HANDOFF = {'SPAWN_ENEMY_ABS', 'SPAWN_ENEMY_REL', 'INIT_INTERP', 'RUN_EX_INS', 'SET_EX_INS'}


def run_original(sub: int, stage: int, difficulty: int = 3, frames: int = 1200) -> list[str]:
    try:
        result = subprocess.run(
            [str(HEADLESS / 'headless.exe'), f'th07.data/ecldata{stage}.ecl', str(sub),
             str(difficulty), str(frames), '0'],
            capture_output=True, text=True, timeout=20, cwd=HEADLESS)
    except subprocess.TimeoutExpired:
        return ['TIMEOUT']
    return result.stdout.splitlines()


def run_lua(sub: int, stage: int, difficulty: int = 3, steps: int = 30000) -> list[str]:
    try:
        result = subprocess.run(
            [str(DRIVER), str(RUNNER), str(ROOT / f'test/ecldata{stage}_lua.lua'), str(sub),
             str(steps), str(difficulty), '0'],
            capture_output=True, text=True, timeout=20)
    except subprocess.TimeoutExpired:
        return ['TIMEOUT']
    if result.returncode != 0:
        return ['ERROR']
    return result.stdout.splitlines()


def names(lines: list[str]) -> list[str]:
    return [m.group(1) for m in (LINE.search(line) for line in lines) if m]


def main() -> int:
    stage = int(sys.argv[1]) if len(sys.argv) > 1 else 6
    early_only = '--early' in sys.argv

    data = (ROOT / f'build/run/th07.data/ecldata{stage}.ecl').read_bytes()
    count = struct.unpack_from('<h', data, 0)[0]

    report = []
    for sub in range(count):
        original = names(run_original(sub, stage))
        lua = names(run_lua(sub, stage))

        shared = min(len(original), len(lua))
        difference = None
        for index in range(shared):
            if original[index] != lua[index]:
                difference = index
                break

        if difference is None:
            continue

        # The first handoff in the part both agree on. A difference after it is the two sides
        # differing about something the game does, not about the script.
        handoff = next((i for i, name in enumerate(original[:shared]) if name in HANDOFF), None)
        before_handoff = handoff is None or difference < handoff

        report.append((sub, difference, original[difference], lua[difference], before_handoff))

    print(f'stage {stage}: {len(report)} subroutines disagree')
    for sub, index, was, is_, before in report:
        if early_only and not before:
            continue
        mark = '  ' if before else '~ '
        print(f'{mark}sub {sub:3} at {index:4}  original {was:22} lua {is_}')

    early = sum(1 for entry in report if entry[4])
    print(f'\n{early} disagree before the game takes over')
    return 0


if __name__ == '__main__':
    sys.exit(main())
