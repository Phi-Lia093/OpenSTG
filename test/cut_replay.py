"""Cut a trace at the point a stage starts over, when the later copy adds nothing.

Two plays of one stage were written to the same file. The first reaches fifty-five subroutines; the
second reaches twenty-eight, all of which the first already has. Keeping both means every later
comparison reads the same instructions twice and reports a stage as covered twice over.

The cut is made only after checking that the later play's subroutines are all in the earlier one: a
play that reached something new would be worth keeping, and cutting it would lose it.

    python test/cut_replay.py build/run/ecltrace.txt            # report only
    python test/cut_replay.py build/run/ecltrace.txt --write
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHUTDOWN = ROOT / '.tools/shutdown-check'

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')


def plays(lines: list[str]) -> list[tuple[int, int, str]]:
    """Where the stage's scheduler was entered, as (line number, one-based)."""
    starts = []
    for number, line in enumerate(lines, 1):
        run = RUN_LINE.match(line)
        if not run or int(run.group(3)) != 0 or int(run.group(4)) != 0:
            continue
        tick = re.search(r'instr=\+(\d+)', line)
        if tick and int(tick.group(1)) == 0:
            starts.append((number, int(run.group(2)), run.group(1)))
    if not starts:
        return []
    first_sub = starts[0][1]
    return [start for start in starts if start[1] == first_sub]


def main() -> int:
    write = '--write' in sys.argv
    positional = [argument for argument in sys.argv[1:] if not argument.startswith('--')]
    path = Path(positional[0]) if positional else ROOT / 'build/run/ecltrace.txt'
    lines = path.read_text(encoding='utf-8', errors='replace').splitlines()

    starts = plays(lines)
    print(f'{path.name}: {len(lines)} lines, the stage was entered {len(starts)} times')
    if len(starts) < 2:
        print('nothing to cut')
        return 0

    bounds = [start[0] for start in starts] + [len(lines) + 1]

    def covered(index: int) -> set[int]:
        region = lines[bounds[index] - 1:bounds[index + 1] - 1]
        subs = set()
        for line in region:
            run = RUN_LINE.match(line)
            if run:
                subs.add(int(run.group(2)))
        return subs

    first = covered(0)
    print(f'the first play reaches {len(first)} subroutines')
    cut_at = None
    for index in range(1, len(starts)):
        later = covered(index)
        new = later - first
        print(f'play {index + 1} reaches {len(later)} subroutines, {len(new)} of them new: '
              f'{sorted(new)}')
        if new:
            print('  it reaches something the first did not, so it is kept')
            continue
        if cut_at is None:
            cut_at = bounds[index]

    if cut_at is None:
        print('\nnothing to cut: every later play adds something')
        return 0

    print(f'\ncutting at line {cut_at} removes {len(lines) - cut_at + 1} lines')

    if '--write' not in sys.argv:
        print('(report only; pass --write to cut the file)')
        return 0

    archive = path.with_suffix('.full.txt')
    archive.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    path.write_text('\n'.join(lines[:cut_at - 1]) + '\n', encoding='utf-8')
    print(f'the whole file was kept as {archive.name}; {path.name} now holds the first play')
    return 0


if __name__ == '__main__':
    sys.exit(main())
