"""What a trace actually contains: the runs it holds, in order, and where one stops and another starts.

Repeated watch runs write into the same file, so a trace can hold more than one play of a stage, and
each play is worth keeping only if it shows something the others did not. This lists the plays in
the order they appear, by the stage's scheduler being entered at its first instruction.
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/run/ecltrace.txt'
    lines = path.read_text(encoding='utf-8', errors='replace').splitlines()
    print(f'{path.name}: {len(lines)} lines')

    # The first subroutine the file mentions is the one the stage starts with.
    entries = []
    for number, line in enumerate(lines, 1):
        run = RUN_LINE.match(line)
        if not run or int(run.group(3)) != 0 or int(run.group(4)) != 0:
            continue
        tick = re.search(r'instr=\+(\d+)', line)
        if tick and int(tick.group(1)) == 0:
            entries.append((number, int(run.group(2)), run.group(1)))

    first_sub = entries[0][1] if entries else None
    plays = [entry for entry in entries if entry[1] == first_sub]

    print(f'\nthe stage starts with sub {first_sub}; it was entered {len(plays)} times:')
    previous = None
    for index, (line, sub, enemy) in enumerate(plays):
        span = '' if previous is None else f'  ({line - previous} lines since the last)'
        print(f'  play {index + 1}: line {line:8}  enemy {enemy}{span}')
        previous = line

    if plays:
        last = plays[-1][0]
        print(f'\nthe last play runs from line {last} to the end: {len(lines) - last + 1} lines')

    # What each play covers, by subroutine, so two of them can be compared for what they add.
    if len(plays) > 1:
        bounds = [p[0] for p in plays] + [len(lines) + 1]
        print('\nsubroutines each play reaches:')
        for index in range(len(plays)):
            region = lines[bounds[index] - 1:bounds[index + 1] - 1]
            subs = Counter()
            for line in region:
                run = RUN_LINE.match(line)
                if run:
                    subs[int(run.group(2))] += 1
            print(f'  play {index + 1}: {len(subs)} subroutines, busiest '
                  f'{subs.most_common(3)}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
