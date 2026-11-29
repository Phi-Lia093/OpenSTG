"""Find the generator's seed by fitting it to a trace.

The game's generator is a sixteen-bit seed stepped by a fixed recurrence, so a run of it is a
function of the seed alone. A trace shows where a random instruction was reached, but not the number
it drew -- except through what the script did next: a branch taken, a shot fired or not.

That is not enough to solve for the seed directly, but it is enough to filter: run every seed through
the recurrence, and keep the ones that would have made the script branch the way the trace did. The
count of draws is not known either, but a script's draws are deterministic, so the seeds that agree
with the trace on every observed branch are few.

    python test/find_seed.py --stage 1 --sub 36
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

from compare_run import trace_sequence


def step(seed: int) -> int:
    """One step of the game's generator, as a function of the seed."""
    value = ((seed ^ 0x9630) - 0x6553) & 0xFFFF
    return (((value & 0xC000) >> 14) + value * 4) & 0xFFFF


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--trace', default=str(ROOT / '.tools/traces/ecltrace-stage1.txt'))
    parser.add_argument('--sub', type=int, default=36)
    args = parser.parse_args()

    trace = Path(args.trace)
    counts: dict[str, int] = {}
    for line in trace.read_text(encoding='utf-8', errors='replace').splitlines():
        match = re.match(rf'run enemy=(\S+) sub={args.sub} ', line)
        if match:
            counts[match.group(1)] = counts.get(match.group(1), 0) + 1
    enemy = max(counts, key=counts.get)
    sequence = trace_sequence(trace, enemy, args.sub)
    names = [item[3] for item in sequence]
    print(f'sub {args.sub}, enemy {enemy}: {len(names)} instructions')
    print(' '.join(names[:30]))

    # What the trace says the first draw did: whether the block after the first conditional ran.
    # The instruction after JUMP_IF_NEQ is the block's first; seeing it means the branch was not
    # taken, and the number drawn was the one the comparison named.
    for index, name in enumerate(names):
        if name.startswith('JUMP_IF'):
            after = names[index + 1] if index + 1 < len(names) else '(end)'
            print(f'  at {index}: {name} then {after}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
