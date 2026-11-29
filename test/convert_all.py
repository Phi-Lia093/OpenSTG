"""Convert every remaining stage and compare it, so a stage's state is one line.

Two stages were converted by hand, one subroutine at a time, and what that produced was a set of
faults that were not about those subroutines at all: a float condition compared as an integer, a
method written for fewer arguments than its instruction carries. Those are fixed, and they were
found by converting a stage and looking at what disagreed.

This runs the same loop over every stage: convert, compare, and report what disagrees and why.

    python test/convert_all.py              # every stage not yet done
    python test/convert_all.py 3 4 5
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

LINE = re.compile(
    r'^agreed:\s+(\d+)|^differed:\s+(\d+)|^needed the game:\s+(\d+)|^  sub\s+(\d+)\s+original\s+(\d+)\s+lua\s+(\d+)\s+(.*)$',
    re.M)


def convert(stage: int) -> bool:
    name = f'ecldata{stage}'
    result = subprocess.run([sys.executable, 'test/build_stage.py', name], capture_output=True,
                            text=True, cwd=ROOT, timeout=600)
    if result.returncode != 0:
        print(result.stderr[-1500:])
        return False
    print('  ' + result.stdout.strip().splitlines()[0])
    return True


def compare(stage: int) -> tuple[int, int, int, list[str]]:
    name = f'ecldata{stage}'
    result = subprocess.run(
        [sys.executable, 'test/compare_interpreters.py', '--stage', f'test/{name}_lua.lua',
         '--ecl', f'{name}.ecl'],
        capture_output=True, text=True, cwd=ROOT, timeout=3600)

    agreed = differed = needed = 0
    reasons: list[str] = []
    for match in LINE.finditer(result.stdout):
        if match.group(1):
            agreed = int(match.group(1))
        elif match.group(2):
            differed = int(match.group(2))
        elif match.group(3):
            needed = int(match.group(3))
        elif match.group(4):
            reasons.append(f'    sub {match.group(4):>3}  {match.group(7)[:100]}')
    return agreed, differed, needed, reasons


def main() -> int:
    stages = [int(arg) for arg in sys.argv[1:]] or list(range(3, 9))

    totals = []
    for stage in stages:
        print(f'\n=== stage {stage} ===')
        if not convert(stage):
            print('  did not convert')
            continue
        agreed, differed, needed, reasons = compare(stage)
        totals.append((stage, agreed, differed, needed))
        print(f'  agreed {agreed}, differed {differed}, needed the game {needed}')
        for reason in reasons[:12]:
            print(reason)

    print('\n=== summary ===')
    for stage, agreed, differed, needed in totals:
        print(f'  stage {stage}: agreed {agreed:3}  differed {differed:3}  needed {needed:3}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
