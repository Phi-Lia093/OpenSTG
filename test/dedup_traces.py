"""Cut every raw trace at the point its stage starts over, keeping the raw file.

A recording run that finishes a stage and carries on writes the stage's scripts again. The second
play says nothing the first did, and doubling the file makes every later comparison read the same
instructions twice.

The cut is made only where the later play reaches nothing the earlier one did not; a play that
reached something new is kept whole, because cutting it would lose it.

    python test/dedup_traces.py            # report
    python test/dedup_traces.py --write
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RUN_DIR = ROOT / 'build/run'
OUT_DIR = ROOT / '.tools/traces'

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')


def plays(lines: list[str]) -> list[tuple[int, int]]:
    """Where the stage's scheduler was entered at its first instruction, as (line, index)."""
    starts = []
    for number, line in enumerate(lines, 1):
        run = RUN_LINE.match(line)
        if not run or int(run.group(3)) != 0 or int(run.group(4)) != 0:
            continue
        tick = re.search(r'instr=\+(\d+)', line)
        if tick and int(tick.group(1)) == 0:
            starts.append((number, int(run.group(2))))
    if not starts:
        return []
    first_sub = starts[0][1]
    return [start for start in starts if start[1] == first_sub]


def covered_subs(lines: list[str]) -> set[int]:
    subs = set()
    for line in lines:
        run = RUN_LINE.match(line)
        if run:
            subs.add(int(run.group(2)))
    return subs


def main() -> int:
    write = '--write' in sys.argv
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    raws = sorted(RUN_DIR.glob('ecltrace-stage*.raw.txt'))
    if not raws:
        print('no raw traces')
        return 1

    for raw in raws:
        stage = re.search(r'stage(\d+)', raw.name).group(1)
        lines = raw.read_text(encoding='utf-8', errors='replace').splitlines()
        starts = plays(lines)
        bounds = [start[0] for start in starts] + [len(lines) + 1]

        print(f'\n{raw.name}: {len(lines)} lines, {len(starts)} play(s)')

        if len(starts) <= 1:
            keep = len(lines)
            print('  one play; nothing to cut')
        else:
            first = covered_subs(lines[bounds[0] - 1:bounds[1] - 1])
            print(f'  play 1 reaches {len(first)} subroutines')
            keep = len(lines)
            for index in range(1, len(starts)):
                later = covered_subs(lines[bounds[index] - 1:bounds[index + 1] - 1])
                new = later - first
                print(f'  play {index + 1} reaches {len(later)}, {len(new)} new: {sorted(new)}')
                if new:
                    print('    it adds something, so it is kept')
                    continue
                if keep == len(lines):
                    keep = bounds[index] - 1
                    print(f'    cutting here: {len(lines) - keep} lines removed')
                first = first | later

        target = OUT_DIR / f'ecltrace-stage{stage}.txt'
        print(f'  keeping {keep} lines -> {target.relative_to(ROOT)}')
        if write:
            target.write_text('\n'.join(lines[:keep]) + '\n', encoding='utf-8')
            # The raw file stays where it is; a copy is kept beside the cut so the archive is whole.
            shutil.copy2(raw, OUT_DIR / raw.name)

    if not write:
        print('\n(report only; pass --write to cut and archive)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
