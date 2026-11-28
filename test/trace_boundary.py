"""Why the trace for some subroutines shows another subroutine's instructions at position zero.

`trace_sequence` starts recording at the first `run` line for the subroutine and copies every
instruction until the subroutine is entered again. It does not check that each instruction belongs
to a `run` line for the same subroutine -- so a callee's instructions, recorded after a `run` line
naming the callee, are appended to the caller's sequence.

This prints, for one subroutine, the `run` lines that were in effect as the sequence was built, so
the boundary can be seen.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

RUN_LINE = re.compile(r'run enemy=(\S+) sub=(\d+) depth=(\d+) t=(\d+)')
INSTR_LINE = re.compile(r'\s+instr enemy=(\S+) \+(\d+) id=(-?\d+) time=(\d+)')


def main() -> int:
    sub = int(sys.argv[1]) if len(sys.argv) > 1 else 26
    trace = ROOT / 'build/run/ecltrace.txt'

    # The enemy that ran this subroutine most.
    counts = {}
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        run = RUN_LINE.match(line)
        if run and int(run.group(2)) == sub:
            counts[run.group(1)] = counts.get(run.group(1), 0) + 1
    if not counts:
        print('no enemy ran it')
        return 1
    enemy = max(counts, key=counts.get)
    print(f'sub {sub}, enemy {enemy}')

    current = None
    shown = 0
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        run = RUN_LINE.match(line)
        if run:
            if run.group(1) == enemy:
                current = (int(run.group(2)), int(run.group(3)), int(run.group(4)))
                if current[0] == sub or shown == 0:
                    pass
            continue
        instr = INSTR_LINE.match(line)
        if instr and current and instr.group(1) == enemy:
            print(f'  sub={current[0]} depth={current[1]} t={current[2]}  +{instr.group(2)} id={instr.group(3)}')
            shown += 1
            if shown >= 20:
                break
    return 0


if __name__ == '__main__':
    sys.exit(main())
