"""Find where a stage's scripts start over, by the enemy that runs the stage's timeline.

A replay begins the same way the first run did: the stage's scheduler entry is entered again, from
its first instruction, by an enemy whose address was handed out again. Looking for the scheduler
specifically -- rather than for any script beginning at zero, which every enemy does -- is what
finds the boundary.

    python test/find_replay.py build/run/ecltrace.txt [sub]
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/ecltrace.txt'
    wanted = int(sys.argv[2]) if len(sys.argv) > 2 else None

    entries = []
    counts = Counter()
    with path.open(encoding='utf-8', errors='replace') as handle:
        for number, line in enumerate(handle, 1):
            run = RUN_LINE.match(line)
            if not run:
                continue
            sub, depth, clock = int(run.group(2)), int(run.group(3)), int(run.group(4))
            counts[sub] += 1
            if depth != 0 or clock != 0:
                continue
            tick = re.search(r'instr=\+(\d+)', line)
            if tick and int(tick.group(1)) == 0:
                entries.append((number, sub, run.group(1)))

    if wanted is None:
        wanted = counts.most_common(1)[0][0]
        print(f'busiest subroutine: {wanted}')

    matching = [(line, sub, enemy) for line, sub, enemy in entries if sub == wanted]
    print(f'\nentries of sub {wanted} at its first instruction with the clock at zero:')
    for line, sub, enemy in matching:
        print(f'  line {line:8}  enemy {enemy}')

    if len(matching) > 1:
        cut = matching[1][0]
        total = sum(1 for _ in path.open(encoding='utf-8', errors='replace'))
        print(f'\nthe second beginning is line {cut}; the file has {total} lines')
        print(f'cutting there removes {total - cut + 1} lines '
              f'({100.0 * (total - cut + 1) / total:.0f}% of the file)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
